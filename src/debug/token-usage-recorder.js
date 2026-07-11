const fs = require('fs');
const path = require('path');
const { program } = require('commander');
const util = require('../common-utils/util');

function toIsoString(value) {
    if (!value) {
        return new Date().toISOString();
    }
    if (value instanceof Date) {
        return value.toISOString();
    }
    return new Date(value).toISOString();
}

function numberOrNull(value) {
    return Number.isFinite(value) ? value : null;
}

function getTokenValue(usage, keys) {
    if (!usage) {
        return null;
    }
    for (let key of keys) {
        if (Number.isFinite(usage[key])) {
            return usage[key];
        }
    }
    return null;
}

function serializeError(error) {
    if (!error) {
        return null;
    }

    return {
        name: error.name,
        message: error.message || String(error),
        status: error.status,
        code: error.code,
        type: error.type
    };
}

function getTextLength(content) {
    if (typeof content === 'string') {
        return content.length;
    }
    if (Array.isArray(content)) {
        return content.reduce((total, item) => {
            if (item && typeof item.text === 'string') {
                return total + item.text.length;
            }
            return total;
        }, 0);
    }
    return 0;
}

function getRequestTextLength(messages) {
    return messages.reduce((total, message) => total + getTextLength(message.content), 0);
}

function incrementModelSummary(summary, record) {
    let model = record.response_model || record.request_model || 'unknown';
    if (!summary.by_model[model]) {
        summary.by_model[model] = {
            call_count: 0,
            successful_call_count: 0,
            failed_call_count: 0,
            prompt_tokens: 0,
            completion_tokens: 0,
            total_tokens: 0,
            missing_usage_call_count: 0
        };
    }

    let modelSummary = summary.by_model[model];
    modelSummary.call_count++;
    if (record.success) {
        modelSummary.successful_call_count++;
    } else {
        modelSummary.failed_call_count++;
    }

    if (record.usage.prompt_tokens === null && record.usage.completion_tokens === null && record.usage.total_tokens === null) {
        modelSummary.missing_usage_call_count++;
        return;
    }

    modelSummary.prompt_tokens += record.usage.prompt_tokens || 0;
    modelSummary.completion_tokens += record.usage.completion_tokens || 0;
    modelSummary.total_tokens += record.usage.total_tokens || 0;
}

function incrementBridgeSummary(summary, record) {
    let bridgeId = record.bridge_id || 'unknown';
    if (!summary.by_bridge[bridgeId]) {
        summary.by_bridge[bridgeId] = {
            call_count: 0,
            successful_call_count: 0,
            failed_call_count: 0,
            prompt_tokens: 0,
            completion_tokens: 0,
            total_tokens: 0,
            missing_usage_call_count: 0
        };
    }

    let bridgeSummary = summary.by_bridge[bridgeId];
    bridgeSummary.call_count++;
    if (record.success) {
        bridgeSummary.successful_call_count++;
    } else {
        bridgeSummary.failed_call_count++;
    }

    if (record.usage.prompt_tokens === null && record.usage.completion_tokens === null && record.usage.total_tokens === null) {
        bridgeSummary.missing_usage_call_count++;
        return;
    }

    bridgeSummary.prompt_tokens += record.usage.prompt_tokens || 0;
    bridgeSummary.completion_tokens += record.usage.completion_tokens || 0;
    bridgeSummary.total_tokens += record.usage.total_tokens || 0;
}

class TokenUsageRecorder {
    constructor() {
        this.runStartedAt = new Date();
        this.initialized = false;
        this.finished = false;
        this.hooksRegistered = false;
        this.exitReason = undefined;
        this.nextCallId = 1;
        this.outputDir = undefined;
        this.usageFilepath = undefined;
        this.summaryFilepath = undefined;
        this.pendingCalls = new Map();
        this.summary = {
            call_count: 0,
            successful_call_count: 0,
            failed_call_count: 0,
            prompt_tokens: 0,
            completion_tokens: 0,
            total_tokens: 0,
            missing_usage_call_count: 0,
            first_call_time: null,
            last_call_time: null,
            by_model: {},
            by_bridge: {}
        };
    }

    initialize() {
        if (this.initialized) {
            return;
        }

        this.outputDir = util.getOutputDir();
        this.usageFilepath = path.join(this.outputDir, 'token_usage.jsonl');
        this.summaryFilepath = path.join(this.outputDir, 'token_summary.json');
        fs.mkdirSync(this.outputDir, { recursive: true });
        fs.writeFileSync(this.usageFilepath, '');
        this.initialized = true;
    }

    registerProcessHooks() {
        if (this.hooksRegistered) {
            return;
        }

        this.hooksRegistered = true;

        process.once('exit', (code) => {
            this.finish({ exitCode: code });
        });

        process.once('SIGINT', () => {
            this.setExitReason('signal:SIGINT');
            this.finish({ exitCode: 130, signal: 'SIGINT' });
            process.exit(130);
        });

        process.once('SIGTERM', () => {
            this.setExitReason('signal:SIGTERM');
            this.finish({ exitCode: 143, signal: 'SIGTERM' });
            process.exit(143);
        });
    }

    setExitReason(reason) {
        if (!this.exitReason) {
            this.exitReason = reason;
        }
    }

    startApiCall({ bridgeId, requestModel, messages, attempt, maxAttempts }) {
        try {
            this.initialize();
        } catch (recordingError) {
            console.warn(`[WARN] Failed to initialize token usage recorder: ${recordingError.message || recordingError}`);
        }

        let call = {
            callId: this.nextCallId++,
            bridgeId,
            requestModel,
            messages,
            startTime: new Date(),
            attempt,
            maxAttempts
        };
        this.pendingCalls.set(call.callId, call);
        return call;
    }

    finishApiCall(call, { response, error, endTime = new Date(), incomplete = false }) {
        if (!call) {
            return;
        }

        this.pendingCalls.delete(call.callId);
        this.recordApiCall({
            callId: call.callId,
            bridgeId: call.bridgeId,
            requestModel: call.requestModel,
            response,
            error,
            messages: call.messages,
            startTime: call.startTime,
            endTime,
            durationMs: endTime - call.startTime,
            attempt: call.attempt,
            maxAttempts: call.maxAttempts,
            incomplete
        });
    }

    recordApiCall({ callId, bridgeId, requestModel, response, error, messages, startTime, endTime, durationMs, attempt, maxAttempts, incomplete = false }) {
        try {
            this.initialize();
            let usage = response && (response.usage || (response.data && response.data.usage));
            let promptTokens = getTokenValue(usage, ['prompt_tokens', 'input_tokens', 'inputTokens']);
            let completionTokens = getTokenValue(usage, ['completion_tokens', 'output_tokens', 'outputTokens']);
            let totalTokens = getTokenValue(usage, ['total_tokens', 'totalTokens']);
            if (totalTokens === null && promptTokens !== null && completionTokens !== null) {
                totalTokens = promptTokens + completionTokens;
            }

            let success = !error;
            let record = {
                schema_version: 1,
                call_id: callId || this.nextCallId++,
                bridge_id: bridgeId,
                success,
                incomplete,
                start_time: toIsoString(startTime),
                end_time: toIsoString(endTime),
                duration_ms: numberOrNull(durationMs),
                attempt,
                max_attempts: maxAttempts,
                request_model: requestModel,
                response_model: response && response.model ? response.model : null,
                model: response && response.model ? response.model : requestModel,
                model_endpoint: program.opts().modelEndpoint || null,
                request_message_count: Array.isArray(messages) ? messages.length : null,
                request_text_characters: Array.isArray(messages) ? getRequestTextLength(messages) : null,
                response_id: response && response.id ? response.id : null,
                finish_reason: response && response.choices && response.choices[0] ? response.choices[0].finish_reason : null,
                usage: {
                    prompt_tokens: promptTokens,
                    completion_tokens: completionTokens,
                    total_tokens: totalTokens,
                    raw: usage || null
                },
                error: serializeError(error)
            };

            fs.appendFileSync(this.usageFilepath, JSON.stringify(record) + '\n');
            this.updateSummary(record);
        } catch (recordingError) {
            console.warn(`[WARN] Failed to record token usage: ${recordingError.message || recordingError}`);
        }
    }

    updateSummary(record) {
        this.summary.call_count++;
        if (record.success) {
            this.summary.successful_call_count++;
        } else {
            this.summary.failed_call_count++;
        }

        if (!this.summary.first_call_time) {
            this.summary.first_call_time = record.start_time;
        }
        this.summary.last_call_time = record.end_time;

        if (record.usage.prompt_tokens === null && record.usage.completion_tokens === null && record.usage.total_tokens === null) {
            this.summary.missing_usage_call_count++;
        } else {
            this.summary.prompt_tokens += record.usage.prompt_tokens || 0;
            this.summary.completion_tokens += record.usage.completion_tokens || 0;
            this.summary.total_tokens += record.usage.total_tokens || 0;
        }

        incrementModelSummary(this.summary, record);
        incrementBridgeSummary(this.summary, record);
    }

    recordPendingCalls(endedAt) {
        for (let call of Array.from(this.pendingCalls.values())) {
            this.finishApiCall(call, {
                endTime: endedAt,
                incomplete: true,
                error: {
                    name: 'RunEnded',
                    message: 'Run ended before the LLM call completed.'
                }
            });
        }
    }

    finish(context = {}) {
        if (this.finished) {
            return;
        }

        try {
            this.initialize();
            let endedAt = new Date();
            this.recordPendingCalls(endedAt);
            let summary = {
                schema_version: 1,
                run_started_at: this.runStartedAt.toISOString(),
                run_ended_at: endedAt.toISOString(),
                duration_ms: endedAt - this.runStartedAt,
                exit_code: context.exitCode,
                exit_signal: context.signal,
                exit_reason: this.exitReason || (context.exitCode === 0 ? 'completed' : 'exited'),
                pid: process.pid,
                output_dir: this.outputDir,
                token_usage_jsonl: this.usageFilepath,
                token_summary_json: this.summaryFilepath,
                token_totals_source: 'provider_reported_usage',
                note: 'Failed or timed-out calls may not include token counts when the provider did not return usage.',
                ...this.summary
            };

            fs.writeFileSync(this.summaryFilepath, JSON.stringify(summary, null, 2) + '\n');
            this.finished = true;
        } catch (recordingError) {
            console.warn(`[WARN] Failed to write token summary: ${recordingError.message || recordingError}`);
        }
    }
}

module.exports = new TokenUsageRecorder();
