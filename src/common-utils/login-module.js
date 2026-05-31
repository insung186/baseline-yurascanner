const chalk = require('chalk');
const { program } = require('commander');
const util = require('./util');

// Define chalk color
const loginInfo = chalk.bold.hex('#ff5f15');
const errorColor = chalk.bold.red;

class LoginModule {
    constructor(pageWrapper) {
        this.pageWrapper = pageWrapper;
        this.page = pageWrapper.getPageObj();
        this.username = program.opts().username;
        this.password = program.opts().password;

        // Login module is only active if credentials were passed as command line params
        this.active = this.username !== undefined && this.password !== undefined;
    }


    /**
     * Checks whether a login form is present in the current page. If yes, it logs in using the credentials provided in
     * the config.
     * @returns {Promise<void>}
     */
    async loginIfPossible() {
        this.page = this.pageWrapper.getPageObj();

        // If the login module is disabled, do nothing
        if (!this.active) {
            console.log(loginInfo('[INFO] Login module is disabled'));
            return;
        }

        if (await this.#leaveLoginRouteIfAuthenticated()) {
            await util.sleep(2000);
            return;
        }

        if (await this.#hasBrowserAuthState()) {
            console.log(loginInfo('[INFO] Stored login state found; continuing...'));
            await util.sleep(this.#getPostLoginSettleMs());
            return;
        }

        // Try to automatically identify and fill the login form on the current page
        let loginForm;
        try {
            loginForm = await this.#findLoginForm();
        } catch (error) {
            if (await this.#openLikelyLoginDialog()) {
                try {
                    loginForm = await this.#findLoginForm();
                } catch {
                    // Fall through to the formless-login fallback below.
                }
            }

            if (loginForm !== undefined) {
                try {
                    console.log(loginInfo('[INFO] Logging in...'));
                    await util.sleep(2000);
                    await this.#extendBrowserRequestTimeout();

                    await this.#submitAndWaitForLogin(() => this.#fillAndSubmitLoginForm(loginForm));
                } catch (error) {
                    if (error.name !== 'TimeoutError')  {
                        console.log(errorColor('[!] Could not log in: ' + error));
                    }
                }
                await util.sleep(2000);
                return;
            }

            let handledFormlessLogin = await this.#tryFormlessLogin();
            if (!handledFormlessLogin && error.name !== 'TimeoutError')  {
                console.log(errorColor('[!] Could not log in: ' + error));
            }
            await util.sleep(2000);
            return;
        }

        try {
            console.log(loginInfo('[INFO] Logging in...'));
            // Wait for the page to actually load before trying to log in (e.g., required for SuiteCRM)
            await util.sleep(2000);
            await this.#extendBrowserRequestTimeout();

            await this.#submitAndWaitForLogin(() => this.#fillAndSubmitLoginForm(loginForm));
        } catch (error) {
            if (error.name !== 'TimeoutError')  {
                console.log(errorColor('[!] Could not log in: ' + error));
            }
        }

        // Additional waiting time in case waitForNavigation does not suffice
        await util.sleep(2000);
    }


    /**
     * Identifies a potential login form out of all forms in a page.
     *
     * @param {puppeteer.Page} page
     * @returns {Promise<void>}
     */
    async #findLoginForm() {
        await this.page.waitForSelector('form', {timeout: this.#getLoginElementWaitTimeout()});
        // Get all forms on page
        let loginForm = await this.page.evaluateHandle(() => {
            let forms = document.getElementsByTagName('form');

            for (let form of forms) {
                let inputs = form.getElementsByTagName('input');

                // If there are too many input fields, it is probably not a login form (could be registration instead)
                let counter = 0;
                let found = false;
                for (let input of inputs) {
                    if (input.type !== 'hidden') {
                        counter += 1;
                    }
                    // Check whether there is a password input field
                    if (input.type === 'password') {
                        found = true;
                    }
                }
                if (counter > 10) {
                    continue;
                }
                if (found) {
                    return form;
                }
            }
        });

        if (loginForm.asElement() === null) {
            throw 'No login form found!';
        } else {
            return loginForm;
        }
        /*
        let jsonValue;
        try {       // Sometimes, a "Could not serialize referenced object" error occurs
            jsonValue = await loginForm.jsonValue();
        } catch {   // We can ignore it since the actual value is not "undefined" in this case
            return loginForm;
        }

        if (await jsonValue === undefined) {
            throw 'No login form found!';
        } else {
            return loginForm;
        }
        */
    }


    async #fillAndSubmitLoginForm(form) {
        // OpenEMR has an invisible email field that may not be altered
        let usernameFieldTypes = program.opts().openemrFix ? ['text'] : ['text', 'email'];

        let formElems = await this.pageWrapper.getFormElements(form);
        let submitBtn;
        let fallbackSubmitBtn;
        for (let formElem of formElems) {
            let elemType = await formElem.evaluate(x => x.type);
            let elemTag = await formElem.evaluate(x => x.tagName);

            if (usernameFieldTypes.includes(elemType)) {
                // Sometimes, the username might be prefilled. Clear it so that do not have cases like "useruser"
                await this.pageWrapper.clearInput(formElem);
                await formElem.type(this.username, {delay: 100});
            } else if (elemType === 'password') {
                await this.pageWrapper.clearInput(formElem);
                await formElem.type(this.password, {delay: 100});
            } else if (elemType === 'submit' || elemType === 'button' || elemTag === 'BUTTON') {
                if (elemType === 'submit' && submitBtn === undefined) {
                    submitBtn = formElem;
                } else if (await this.#isLikelySubmitElement(formElem)) {
                    submitBtn = formElem;
                } else if (fallbackSubmitBtn === undefined) {
                    fallbackSubmitBtn = formElem;
                }
            }
        }
        if (submitBtn === undefined) {
            submitBtn = fallbackSubmitBtn;
        }
        await util.sleep(500);

        if (submitBtn !== undefined) {
            // If submit button has been identified, click it
            try {
                await submitBtn.click();
                return;
            } catch {
                // fallback
            }
        }
        // Fallback
        await form.evaluate(x => x.submit());
    }


    async #tryFormlessLogin() {
        let fields = await this.#findFormlessLoginFields();
        if (fields === undefined) {
            return false;
        }

        console.log(loginInfo('[INFO] Logging in without a form...'));
        await util.sleep(2000);
        await this.#extendBrowserRequestTimeout();

        await this.pageWrapper.clearInput(fields.usernameField);
        await fields.usernameField.type(this.username, {delay: 100});
        await this.pageWrapper.clearInput(fields.passwordField);
        await fields.passwordField.type(this.password, {delay: 100});
        await util.sleep(500);

        let submitBtn = await this.#findLikelySubmitButton();
        await this.#submitAndWaitForLogin(() => {
            return submitBtn !== undefined ? submitBtn.click() : this.#pressEnter(fields.passwordField);
        });

        return true;
    }


    async #findFormlessLoginFields() {
        try {
            await this.page.waitForSelector('input', {timeout: this.#getLoginElementWaitTimeout()});
        } catch {
            return undefined;
        }

        let inputs = await this.page.$$('input');
        if (inputs.length === 0 || inputs.length > 10) {
            return undefined;
        }

        let usableInputs = [];
        for (let input of inputs) {
            let usable = await input.evaluate((el) => {
                return !el.disabled && !el.readOnly && el.type !== 'hidden';
            });
            if (!usable) {
                continue;
            }
            try {
                if (await this.pageWrapper.isObscuredOrInvisible(input)) {
                    continue;
                }
            } catch {
                continue;
            }
            usableInputs.push(input);
        }

        let passwordIndex = -1;
        for (let i = 0; i < usableInputs.length; i++) {
            let elemType = await usableInputs[i].evaluate((el) => el.type);
            if (elemType === 'password') {
                passwordIndex = i;
                break;
            }
        }
        if (passwordIndex < 0) {
            return undefined;
        }

        let usernameFieldTypes = program.opts().openemrFix ? ['text'] : ['text', 'email', 'tel', 'number', 'search'];
        let usernameField;
        for (let i = passwordIndex - 1; i >= 0; i--) {
            let elemType = await usableInputs[i].evaluate((el) => el.type);
            if (usernameFieldTypes.includes(elemType)) {
                usernameField = usableInputs[i];
                break;
            }
        }
        if (usernameField === undefined) {
            return undefined;
        }

        return {
            usernameField,
            passwordField: usableInputs[passwordIndex]
        };
    }


    async #findLikelySubmitButton() {
        let candidates = await this.page.$$('button, input[type="submit"], input[type="button"], [role="button"], a, uni-button, .confirm-btn, .login-btn');

        for (let candidate of candidates) {
            if (!await this.#isLikelySubmitElement(candidate)) {
                continue;
            }
            try {
                if (await this.pageWrapper.isObscuredOrInvisible(candidate)) {
                    continue;
                }
            } catch {
                continue;
            }
            return candidate;
        }
        return undefined;
    }


    async #openLikelyLoginDialog() {
        const selector = 'button, input[type="button"], input[type="submit"], [role="button"], a, .loginTrigger, .login-btn';
        const timeout = this.#getLoginTriggerWaitTimeout();
        const deadline = Date.now() + timeout;

        do {
            let candidates = await this.page.$$(selector);

            for (let candidate of candidates) {
                if (!await this.#isLikelyLoginTrigger(candidate)) {
                    continue;
                }
                try {
                    if (await this.pageWrapper.isObscuredOrInvisible(candidate)) {
                        continue;
                    }
                } catch {
                    continue;
                }

                console.log(loginInfo('[INFO] Opening login dialog...'));
                try {
                    await candidate.click();
                    await util.sleep(1000);
                    return true;
                } catch (error) {
                    console.log(errorColor('[!] Could not open login dialog: ' + error));
                }
            }

            await util.sleep(500);
        } while (Date.now() < deadline);

        return false;
    }


    async #isLikelySubmitElement(element) {
        let text = await util.elementToText(element);
        let normalizedText = text.toLowerCase();
        let submitLabels = [
            'login',
            'log in',
            'sign in',
            'submit',
            '登录',
            '登陆',
            '确定',
            '确认'
        ];
        return submitLabels.some((label) => normalizedText.includes(label));
    }


    async #isLikelyLoginTrigger(element) {
        let text = await util.elementToText(element);
        let normalizedText = text.toLowerCase();
        let rejectLabels = [
            'logout',
            'log out',
            'sign out',
            '退出登录',
            '注销'
        ];
        if (rejectLabels.some((label) => normalizedText.includes(label))) {
            return false;
        }

        let loginLabels = [
            'login',
            'log in',
            'sign in',
            '登录',
            '登陆'
        ];
        return loginLabels.some((label) => normalizedText.includes(label));
    }


    async #submitAndWaitForLogin(submitAction) {
        let previousUrl = this.page.url();
        try {
            await Promise.all([
                submitAction(),
                this.page.waitForNavigation({timeout: 5000})
            ]);
        } catch (error) {
            if (error.name !== 'TimeoutError')  {
                console.log(errorColor('[!] Could not submit login: ' + error));
            }
        }

        await this.#waitForPostLoginState(previousUrl);

        if (await this.#leaveLoginRouteIfAuthenticated()) {
            await this.#waitForPostLoginState(previousUrl);
        }

        if (this.page.url() === previousUrl && await this.#hasBrowserAuthState()) {
            console.log(loginInfo('[INFO] Reloading page after modal login...'));
            try {
                await this.page.reload({waitUntil: 'domcontentloaded', timeout: 120000});
            } catch (error) {
                if (error.name !== 'TimeoutError') {
                    console.log(errorColor('[!] Could not reload after login: ' + error));
                }
            }
            await util.sleep(this.#getPostLoginSettleMs());
        }
    }


    async #waitForPostLoginState(previousUrl) {
        try {
            await this.page.waitForFunction((previousUrl) => {
                const isVisible = (el) => {
                    const style = window.getComputedStyle(el);
                    const rect = el.getBoundingClientRect();
                    return style.visibility !== 'hidden' && style.display !== 'none' && rect.width > 0 && rect.height > 0;
                };
                const hasAuthState = () => {
                    if (document.cookie.toLowerCase().includes('token=')) {
                        return true;
                    }

                    const storages = [window.localStorage, window.sessionStorage].filter(Boolean);
                    for (const storage of storages) {
                        for (let i = 0; i < storage.length; i++) {
                            const key = (storage.key(i) || '').toLowerCase();
                            const value = (storage.getItem(storage.key(i)) || '').toLowerCase();
                            const authLikeKey = key.includes('token') ||
                                key.includes('auth') ||
                                key.includes('session') ||
                                key.includes('user');
                            const authLikeValue = value.includes('bearer ') ||
                                value.includes('access_token') ||
                                value.includes('"token"') ||
                                value.includes('id_token') ||
                                /eyj[a-z0-9_-]+\./i.test(value);
                            if (authLikeKey && authLikeValue) {
                                return true;
                            }
                        }
                    }
                    return false;
                };
                const currentUrl = window.location.href;
                const currentHash = window.location.hash.toLowerCase();
                const urlChangedAwayFromLogin = currentUrl !== previousUrl && !currentHash.includes('login');
                const hasVisiblePassword = Array.from(document.querySelectorAll('input[type="password"]')).some(isVisible);
                return urlChangedAwayFromLogin || (!hasVisiblePassword && (currentUrl !== previousUrl || hasAuthState()));
            }, {timeout: this.#getLoginWaitTimeout()}, previousUrl);
        } catch (error) {
            if (error.name === 'TimeoutError')  {
                console.log(errorColor('[!] Login did not leave the login page before timeout.'));
            } else {
                console.log(errorColor('[!] Could not wait for post-login state: ' + error));
            }
        }

        await util.sleep(1000);
    }


    async #extendBrowserRequestTimeout() {
        let minTimeout = this.#getLoginXhrTimeout();
        if (!Number.isFinite(minTimeout) || minTimeout <= 0) {
            return;
        }

        await this.page.evaluate((minTimeout) => {
            if (window.__yuraExtendedXhrTimeout) {
                return;
            }

            let descriptor = Object.getOwnPropertyDescriptor(XMLHttpRequest.prototype, 'timeout');
            if (!descriptor || typeof descriptor.set !== 'function' || typeof descriptor.get !== 'function') {
                return;
            }

            Object.defineProperty(XMLHttpRequest.prototype, 'timeout', {
                configurable: true,
                enumerable: descriptor.enumerable,
                get: function () {
                    return descriptor.get.call(this);
                },
                set: function (value) {
                    let numericValue = Number(value);
                    if (Number.isFinite(numericValue) && numericValue > 0) {
                        descriptor.set.call(this, Math.max(numericValue, minTimeout));
                    } else {
                        descriptor.set.call(this, value);
                    }
                }
            });
            window.__yuraExtendedXhrTimeout = true;
        }, minTimeout);
    }


    #getLoginXhrTimeout() {
        let minTimeout = Number(process.env.YURA_LOGIN_XHR_TIMEOUT_MS || 60000);
        return Number.isFinite(minTimeout) ? minTimeout : 60000;
    }


    #getLoginWaitTimeout() {
        let waitTimeout = Number(process.env.YURA_LOGIN_WAIT_MS || 0);
        if (Number.isFinite(waitTimeout) && waitTimeout > 0) {
            return waitTimeout;
        }
        return Math.max(this.#getLoginXhrTimeout() + 10000, 60000);
    }


    #getLoginElementWaitTimeout() {
        let waitTimeout = Number(process.env.YURA_LOGIN_FORM_WAIT_MS || 0);
        if (Number.isFinite(waitTimeout) && waitTimeout > 0) {
            return waitTimeout;
        }
        return this.page.url().toLowerCase().includes('login') ? 30000 : 2000;
    }


    #getLoginTriggerWaitTimeout() {
        let waitTimeout = Number(process.env.YURA_LOGIN_TRIGGER_WAIT_MS || 0);
        if (Number.isFinite(waitTimeout) && waitTimeout > 0) {
            return waitTimeout;
        }
        return 5000;
    }


    #getPostLoginSettleMs() {
        let waitTimeout = Number(process.env.YURA_POST_LOGIN_SETTLE_MS || 0);
        if (Number.isFinite(waitTimeout) && waitTimeout > 0) {
            return waitTimeout;
        }
        return 2000;
    }


    async #leaveLoginRouteIfAuthenticated() {
        let result = await this.page.evaluate(() => {
            const isLoginRoute = () => {
                return window.location.hash.toLowerCase().includes('login') ||
                    window.location.pathname.toLowerCase().includes('login');
            };
            const hasAuthStorage = () => {
                const storages = [window.localStorage, window.sessionStorage].filter(Boolean);
                for (const storage of storages) {
                    for (let i = 0; i < storage.length; i++) {
                        const key = (storage.key(i) || '').toLowerCase();
                        const value = (storage.getItem(storage.key(i)) || '').toLowerCase();
                        const authLikeKey = key.includes('token') ||
                            key.includes('auth') ||
                            key.includes('session') ||
                            key.includes('user');
                        const authLikeValue = value.includes('bearer ') ||
                            value.includes('access_token') ||
                            value.includes('"token"') ||
                            value.includes('id_token') ||
                            /eyj[a-z0-9_-]+\./i.test(value);
                        if (authLikeKey && authLikeValue) {
                            return true;
                        }
                    }
                }
                return false;
            };

            if (!isLoginRoute() || !hasAuthStorage()) {
                return false;
            }

            if (window.location.hash) {
                window.location.hash = '#/';
            } else {
                window.location.href = new URL('./', window.location.href).href;
            }
            return true;
        });

        if (result) {
            console.log(loginInfo('[INFO] Stored login state found; leaving login route...'));
        }
        return result;
    }


    async #hasBrowserAuthState() {
        return await this.page.evaluate(() => {
            if (document.cookie.toLowerCase().includes('token=')) {
                return true;
            }

            const storages = [window.localStorage, window.sessionStorage].filter(Boolean);
            for (const storage of storages) {
                for (let i = 0; i < storage.length; i++) {
                    const key = (storage.key(i) || '').toLowerCase();
                    const value = (storage.getItem(storage.key(i)) || '').toLowerCase();
                    const authLikeKey = key.includes('token') ||
                        key.includes('auth') ||
                        key.includes('session') ||
                        key.includes('user');
                    const authLikeValue = value.includes('bearer ') ||
                        value.includes('access_token') ||
                        value.includes('"token"') ||
                        value.includes('id_token') ||
                        /eyj[a-z0-9_-]+\./i.test(value);
                    if (authLikeKey && authLikeValue) {
                        return true;
                    }
                }
            }
            return false;
        });
    }


    async #pressEnter(element) {
        await element.focus();
        await this.page.keyboard.press('Enter');
    }
}

module.exports = LoginModule
