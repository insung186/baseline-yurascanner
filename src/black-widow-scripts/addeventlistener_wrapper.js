/*
 * Runtime interaction collector for YuraScanner.
 *
 * This script is installed with evaluateOnNewDocument, before application
 * scripts run. It deliberately does not add attributes or ids to application
 * nodes: framework DOM diffing and CSS selectors must see the original DOM.
 */
(function installYuraInteractionCollector() {
    // 该脚本通过 evaluateOnNewDocument 在业务脚本之前执行。
    // 安装标志用于避免 SPA 重复初始化或外部代码重复注入时二次包装原生 API。
    if (window.__yuraInteractionCollectorInstalled) {
        return;
    }
    window.__yuraInteractionCollectorInstalled = true;

    var trackedEvents = {
        click: true,
        auxclick: true,
        dblclick: true,
        mousedown: true,
        mouseup: true,
        pointerdown: true,
        pointerup: true,
        contextmenu: true
    };
    var nativeSelector = [
        'a',
        'button',
        'input[type="submit"]',
        'input[type="button"]',
        'input[type="image"]',
        'summary',
        '[onclick]',
        '[role="button"]',
        '[role="link"]'
    ].join(', ');
    var delegatedHeuristicSelector = [
        '[tabindex]:not([tabindex="-1"])',
        '[contenteditable="true"]',
        '[data-action]',
        '[data-click]',
        '.btn',
        '[class*="button"]',
        '[class*="clickable"]'
    ].join(', ');
    var listenerMarker = typeof Symbol === 'function'
        ? Symbol('yuraInteractionListeners')
        : '__yuraInteractionListeners_' + Math.random().toString(36).slice(2);
    // 元素自身的监听信息保存在私有 Symbol 上；这里仅记录 document/window
    // 级委托事件类型，避免旧实现用全局数组强引用已被框架删除的 DOM 节点。
    var delegatedEvents = {};
    var lastStats = null;
    var lastCandidateMap = null;

    function isElement(target) {
        return !!target && target.nodeType === 1;
    }

    function normalizeEventType(type) {
        return String(type || '').toLowerCase();
    }

    function listenerCapture(options) {
        return typeof options === 'boolean' ? options : !!(options && options.capture);
    }

    function markListener(target, type, listener, options) {
        type = normalizeEventType(type);
        if (!trackedEvents[type] || (!listener || (
            typeof listener !== 'function' && typeof listener.handleEvent !== 'function'
        ))) {
            return;
        }

        if (isElement(target)) {
            // 监听可能在元素插入 DOM 前注册。直接给对象挂不可枚举的私有元数据，
            // 不生成 id、不写 data-* 属性，因此不会干扰 Vue/React 的 DOM diff。
            var metadata = target[listenerMarker];
            if (!metadata) {
                metadata = { eventTypes: {}, listeners: {} };
                try {
                    Object.defineProperty(target, listenerMarker, {
                        configurable: true,
                        value: metadata
                    });
                } catch (_) {
                    target[listenerMarker] = metadata;
                }
            }
            metadata.eventTypes[type] = true;
            metadata.listeners[type] = metadata.listeners[type] || [];
            var capture = listenerCapture(options);
            var exists = metadata.listeners[type].some(function(record) {
                return record.listener === listener && record.capture === capture;
            });
            if (!exists) {
                metadata.listeners[type].push({ listener: listener, capture: capture });
            }
        } else if (target === document || target === window) {
            delegatedEvents[type] = true;
        }
    }

    function unmarkListener(target, type, listener, options) {
        type = normalizeEventType(type);
        if (!isElement(target) || !trackedEvents[type]) {
            return;
        }
        var metadata = target[listenerMarker];
        if (!metadata || !metadata.listeners || !metadata.listeners[type]) {
            return;
        }
        var capture = listenerCapture(options);
        metadata.listeners[type] = metadata.listeners[type].filter(function(record) {
            return record.listener !== listener || record.capture !== capture;
        });
        if (metadata.listeners[type].length === 0) {
            delete metadata.listeners[type];
            delete metadata.eventTypes[type];
        }
    }

    var originalAddEventListener = EventTarget.prototype.addEventListener;
    function wrappedAddEventListener(type, listener, options) {
        // 先记录、后调用原生实现；采集异常必须被吞掉，不能改变站点注册事件的行为。
        try {
            markListener(this, type, listener, options);
        } catch (_) {
            // Instrumentation must never break application event registration.
        }
        return originalAddEventListener.apply(this, arguments);
    }
    try {
        Object.defineProperty(wrappedAddEventListener, 'toString', {
            value: function() { return originalAddEventListener.toString(); }
        });
        Object.defineProperty(EventTarget.prototype, 'addEventListener', {
            configurable: true,
            writable: true,
            value: wrappedAddEventListener
        });
    } catch (_) {
        EventTarget.prototype.addEventListener = wrappedAddEventListener;
    }

    var originalRemoveEventListener = EventTarget.prototype.removeEventListener;
    function wrappedRemoveEventListener(type, listener, options) {
        // 按浏览器判定监听唯一性的 type/listener/capture 三元组同步移除元数据，
        // 降低 SPA 组件反复挂载、卸载造成的误报。
        try {
            unmarkListener(this, type, listener, options);
        } catch (_) {}
        return originalRemoveEventListener.apply(this, arguments);
    }
    try {
        Object.defineProperty(wrappedRemoveEventListener, 'toString', {
            value: function() { return originalRemoveEventListener.toString(); }
        });
        Object.defineProperty(EventTarget.prototype, 'removeEventListener', {
            configurable: true,
            writable: true,
            value: wrappedRemoveEventListener
        });
    } catch (_) {
        EventTarget.prototype.removeEventListener = wrappedRemoveEventListener;
    }

    function collectElements(root, result) {
        // 每次 sensor 快照重新遍历当前已连接 DOM，并递归进入可访问的 open Shadow DOM。
        // closed Shadow DOM 和跨域 iframe 受浏览器隔离限制，无法在此枚举。
        var elements;
        try {
            elements = root.querySelectorAll('*');
        } catch (_) {
            return;
        }
        for (var i = 0; i < elements.length; i++) {
            var element = elements[i];
            result.push(element);
            if (element.shadowRoot) {
                collectElements(element.shadowRoot, result);
            }
        }
    }

    function addCandidate(candidateMap, element, source, eventType) {
        if (!isElement(element) || !element.isConnected) {
            return;
        }
        var metadata = candidateMap.get(element);
        if (!metadata) {
            metadata = { sources: {}, eventTypes: {} };
            candidateMap.set(element, metadata);
        }
        metadata.sources[source] = true;
        if (eventType) {
            metadata.eventTypes[eventType] = true;
        }
    }

    function addMarkedListeners(candidateMap, element) {
        var metadata = element[listenerMarker];
        if (!metadata || !metadata.eventTypes) {
            return;
        }
        Object.keys(metadata.eventTypes).forEach(function(type) {
            addCandidate(candidateMap, element, 'addEventListener', type);
        });
    }

    function addEventProperties(candidateMap, element) {
        // onclick="..." 会被 nativeSelector 捕获；此处额外覆盖
        // element.onclick = handler 等不会产生 HTML 属性的赋值方式。
        Object.keys(trackedEvents).forEach(function(type) {
            try {
                if (typeof element['on' + type] === 'function') {
                    addCandidate(candidateMap, element, 'event-property', type);
                }
            } catch (_) {}
        });
    }

    function addVueMetadata(candidateMap, element) {
        // Vue 2 通常最终调用 addEventListener；Vue 3 还可能把 invoker 缓存在 _vei 中。
        // 显式读取该元数据可覆盖 Hook 安装较晚或框架复用 invoker 的场景。
        var invokers = element._vei || element.__vei;
        if (!invokers || typeof invokers !== 'object') {
            return;
        }
        Object.keys(invokers).forEach(function(key) {
            var type = normalizeEventType(key.replace(/^on/, '').split('.')[0]);
            if (trackedEvents[type]) {
                addCandidate(candidateMap, element, 'vue', type);
            }
        });
    }

    function addReactMetadata(candidateMap, element) {
        // React 常把合成事件委托到根节点，真实 onClick 保存在 DOM 节点的内部 props 中。
        // 读取 __reactProps$ 前缀属性，可以把 action 还原到真正的交互元素而不是根容器。
        var propertyNames;
        try {
            propertyNames = Object.getOwnPropertyNames(element);
        } catch (_) {
            return;
        }
        for (var i = 0; i < propertyNames.length; i++) {
            if (propertyNames[i].indexOf('__reactProps$') !== 0) {
                continue;
            }
            var props = element[propertyNames[i]];
            if (!props || typeof props !== 'object') {
                continue;
            }
            Object.keys(props).forEach(function(propName) {
                if (propName.indexOf('on') !== 0 || typeof props[propName] !== 'function') {
                    return;
                }
                var type = normalizeEventType(propName.slice(2).replace(/Capture$/, ''));
                if (trackedEvents[type]) {
                    addCandidate(candidateMap, element, 'react', type);
                }
            });
        }
    }

    function addJQueryMetadata(candidateMap, roots) {
        // jQuery._data 中保留了委托 handler 的 selector；能够解析时直接 querySelectorAll，
        // 比把 document 下大量元素都猜测为可点击目标更准确。
        var jq = window.jQuery;
        if (!jq || typeof jq._data !== 'function') {
            return;
        }
        var jqueryRoots = [document, window].concat(roots);
        for (var i = 0; i < jqueryRoots.length; i++) {
            var root = jqueryRoots[i];
            var events;
            try {
                events = jq._data(root, 'events');
            } catch (_) {
                continue;
            }
            if (!events) {
                continue;
            }
            Object.keys(events).forEach(function(type) {
                type = normalizeEventType(type);
                if (!trackedEvents[type]) {
                    return;
                }
                (events[type] || []).forEach(function(handler) {
                    if (handler.selector) {
                        var scope = root === window ? document : root;
                        var matches;
                        try {
                            matches = scope.querySelectorAll(handler.selector);
                        } catch (_) {
                            return;
                        }
                        for (var j = 0; j < matches.length; j++) {
                            addCandidate(candidateMap, matches[j], 'jquery-delegated', type);
                        }
                    } else if (isElement(root)) {
                        addCandidate(candidateMap, root, 'jquery', type);
                    }
                });
            });
        }
    }

    function buildStats(candidateMap) {
        var stats = {
            total: candidateMap.size,
            sources: {},
            eventTypes: {},
            tags: {},
            delegatedEventTypes: Object.keys(delegatedEvents)
        };
        candidateMap.forEach(function(metadata, element) {
            var tag = String(element.tagName || 'unknown').toLowerCase();
            stats.tags[tag] = (stats.tags[tag] || 0) + 1;
            Object.keys(metadata.sources).forEach(function(source) {
                stats.sources[source] = (stats.sources[source] || 0) + 1;
            });
            Object.keys(metadata.eventTypes).forEach(function(type) {
                stats.eventTypes[type] = (stats.eventTypes[type] || 0) + 1;
            });
        });
        return stats;
    }

    function collectActionCandidates() {
        // 主要流程：枚举当前 DOM -> 合并静态/Hook/属性/框架来源 -> 去重 ->
        // 补充无法解析 selector 的保守委托候选 -> 生成结构化统计。
        var elements = [];
        var candidateMap = new Map();
        collectElements(document, elements);

        for (var i = 0; i < elements.length; i++) {
            var element = elements[i];
            try {
                if (element.matches(nativeSelector)) {
                    addCandidate(candidateMap, element, 'native', 'click');
                }
            } catch (_) {}
            addMarkedListeners(candidateMap, element);
            addEventProperties(candidateMap, element);
            addVueMetadata(candidateMap, element);
            addReactMetadata(candidateMap, element);
        }

        addJQueryMetadata(candidateMap, elements);

        // Native document/window delegation does not expose its selector. Add
        // only conservative semantic candidates; framework-specific metadata
        // above handles Vue/React/jQuery without this heuristic.
        // 原生委托监听无法反射出业务 selector，只在确认存在委托事件后加入带有
        // role/tabindex/data-action/常见 button class 的候选，控制误报规模。
        if (Object.keys(delegatedEvents).length > 0) {
            for (var j = 0; j < elements.length; j++) {
                var delegatedElement = elements[j];
                try {
                    if (delegatedElement.matches(delegatedHeuristicSelector)) {
                        addCandidate(candidateMap, delegatedElement, 'delegated-heuristic', 'click');
                    }
                } catch (_) {}
            }
        }

        lastStats = buildStats(candidateMap);
        lastCandidateMap = candidateMap;
        return Array.from(candidateMap.keys());
    }

    window.__yuraCollectActionCandidates = collectActionCandidates;
    window.__yuraGetActionDiscoveryStats = function() {
        if (!lastStats) {
            collectActionCandidates();
        }
        return lastStats;
    };
    window.__yuraGetInteractionMetadata = function(element) {
        // actuator 点击前通过该接口读取事件类型，从而区分普通点击、双击和右键等操作。
        if (!lastCandidateMap) {
            collectActionCandidates();
        }
        var metadata = lastCandidateMap.get(element);
        return metadata ? {
            sources: Object.keys(metadata.sources),
            eventTypes: Object.keys(metadata.eventTypes)
        } : { sources: [], eventTypes: [] };
    };
})();
