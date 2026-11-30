// SPDX-License-Identifier: MIT
import QtQuick
import QtWebSockets
import "../code/Logic.js" as Logic

Item {
    id: client
    property string serverUrl: "ws://127.0.0.1:4455"
    property string password: ""
    property string microphone: ""
    property bool connected: false
    property bool recordKnown: false
    property bool recording: false
    property bool paused: false
    property real duration: 0
    property bool micKnown: false
    property bool muted: true
    property bool busy: false
    property string errorMessage: ""
    property var inputs: []
    property var pending: ({})
    property int serial: 0
    property double lastReply: 0
    property bool started: false

    // Freeze / unresponsive detection thresholds (configurable for tests).
    property int pollIntervalMs: 1000
    property int stallTimeoutMs: 5000
    property int unresponsiveTimeoutMs: 3000
    property int actionTimeoutMs: 1000
    property int alertClearMs: 10000

    property bool recordingStalled: false
    property int stalledSeconds: 0
    property bool unresponsive: false
    readonly property bool stalled: recordingStalled || unresponsive
    property bool pauseAlert: false
    property bool micAlert: false
    property string alertMessage: ""
    readonly property bool hasAlert: stalled || pauseAlert || micAlert

    property var progressState: null
    property var pendingAction: null

    function reset() {
        connected = false; recordKnown = false; micKnown = false; busy = false; pending = ({});
        recordingStalled = false; stalledSeconds = 0; unresponsive = false;
        pauseAlert = false; micAlert = false; alertMessage = "";
        progressState = null; pendingAction = null;
        pauseAlertClear.stop(); micAlertClear.stop();
    }
    function updateProgress(now) {
        var active = connected && recordKnown && recording && !paused;
        progressState = Logic.nextProgressState(progressState, active, duration, now, stallTimeoutMs);
        recordingStalled = progressState.stalled;
        stalledSeconds = Math.floor(progressState.stalledForMs / 1000);
    }
    function triggerActionAlert(kind, message) {
        if (kind === "pause") { pauseAlert = true; pauseAlertClear.restart(); }
        if (kind === "mic") { micAlert = true; micAlertClear.restart(); }
        alertMessage = message;
    }
    function confirmPendingAction() {
        if (!pendingAction) return;
        if (pendingAction.kind === "pause" && recordKnown && (!recording || paused === pendingAction.expected)) {
            pendingAction = null; pauseAlert = false; pauseAlertClear.stop();
            if (!micAlert) alertMessage = "";
        } else if (pendingAction.kind === "mic" && micKnown && muted === pendingAction.expected) {
            pendingAction = null; micAlert = false; micAlertClear.stop();
            if (!pauseAlert) alertMessage = "";
        }
    }
    function reconnect() {
        if (!started) return;
        socket.active = false; reset(); retry.restart();
    }
    onServerUrlChanged: reconnect()
    onPasswordChanged: reconnect()
    onMicrophoneChanged: {
        micKnown = false;
        if (connected && microphone) request("GetInputMute", {inputName: microphone});
    }
    function request(type, data) {
        if (!connected) return;
        // Avoid concurrent requests of the same kind and unbounded queues.
        for (var key in pending) if (pending[key].type === type) return;
        var id = String(++serial);
        pending[id] = {type: type, microphone: microphone, sent: Date.now()};
        socket.sendTextMessage(JSON.stringify({op:6,d:{requestType:type,requestId:id,requestData:data || {}}}));
    }
    function refresh() {
        request("GetRecordStatus");
        if (microphone) request("GetInputMute", {inputName:microphone});
    }
    function pauseOrResume() {
        if (!connected || !recordKnown || !recording || busy) return;
        var reqType = paused ? "ResumeRecord" : "PauseRecord";
        busy = true; errorMessage = "";
        pauseAlert = false; pauseAlertClear.stop();
        if (!micAlert) alertMessage = "";
        pendingAction = {
            kind: "pause",
            expected: !paused,
            sent: Date.now(),
            reqType: reqType,
            label: paused ? "запись не продолжилась" : "пауза не включилась"
        };
        request(reqType);
    }
    function toggleMicrophone() {
        if (!connected || !micKnown || busy) return;
        busy = true; errorMessage = "";
        micAlert = false; micAlertClear.stop();
        if (!pauseAlert) alertMessage = "";
        pendingAction = {
            kind: "mic",
            expected: !muted,
            sent: Date.now(),
            reqType: "SetInputMute",
            label: muted ? "микрофон не включился" : "микрофон не выключился"
        };
        request("SetInputMute", {inputName:microphone,inputMuted:!muted});
    }
    function receive(text) {
        var msg;
        try { msg = JSON.parse(text); } catch(e) { errorMessage = "Некорректный ответ OBS"; return; }
        var d = msg.d || {};
        if (msg.op === 0) {
            var identify = {rpcVersion:1,eventSubscriptions:76};
            if (d.authentication) identify.authentication = Logic.authentication(password,d.authentication.salt,d.authentication.challenge);
            socket.sendTextMessage(JSON.stringify({op:1,d:identify}));
        } else if (msg.op === 2) {
            connected = true; lastReply = Date.now(); unresponsive = false; errorMessage = "";
            refresh(); request("GetInputList");
        } else if (msg.op === 5) {
            if (d.eventType === "RecordStateChanged") request("GetRecordStatus");
            if (d.eventType === "InputMuteStateChanged" && d.eventData.inputName === microphone) {
                var muteChanged = micKnown && muted !== d.eventData.inputMuted;
                muted = d.eventData.inputMuted; micKnown = true;
                if (muteChanged) { micAlert = false; micAlertClear.stop(); if (!pauseAlert) alertMessage = ""; }
                confirmPendingAction();
            }
            if (["InputCreated","InputRemoved","InputNameChanged","CurrentSceneCollectionChanged"].indexOf(d.eventType) >= 0) {
                micKnown = false; request("GetInputList"); refresh();
            }
        } else if (msg.op === 7) {
            var req = pending[d.requestId];
            if (!req) return;
            delete pending[d.requestId]; lastReply = Date.now(); unresponsive = false;
            var type = req.type, data = d.responseData || {};
            var action = ["PauseRecord","ResumeRecord","SetInputMute"].indexOf(type) >= 0;
            if (action) busy = false;
            if (!d.requestStatus.result) {
                if (type === "GetInputMute") micKnown = false;
                if (type === "GetRecordStatus") { recordKnown = false; updateProgress(Date.now()); }
                errorMessage = (type === "GetInputMute" ? "Проверьте имя микрофона. " : "") + (d.requestStatus.comment || "Ошибка OBS") + " (" + d.requestStatus.code + ")";
                if (action) {
                    var kind = type === "SetInputMute" ? "mic" : "pause";
                    if (pendingAction && pendingAction.kind === kind) pendingAction = null;
                    triggerActionAlert(kind, errorMessage);
                }
                return;
            }
            if (type === "GetRecordStatus") {
                var pauseChanged = recordKnown && (paused !== data.outputPaused || !data.outputActive);
                recordKnown = true; recording = data.outputActive; paused = data.outputPaused;
                duration = data.outputDuration / 1000;
                if (pauseChanged) { pauseAlert = false; pauseAlertClear.stop(); if (!micAlert) alertMessage = ""; }
                updateProgress(Date.now());
                confirmPendingAction();
            } else if (type === "GetInputMute" && req.microphone === microphone) {
                var micStateChanged = micKnown && muted !== data.inputMuted;
                muted = data.inputMuted; micKnown = true;
                if (micStateChanged) { micAlert = false; micAlertClear.stop(); if (!pauseAlert) alertMessage = ""; }
                confirmPendingAction();
            } else if (type === "GetInputList") {
                inputs = (data.inputs || []).map(function(input) { return input.inputName; });
            }
            if (action) refresh();
        }
    }
    WebSocket {
        id: socket
        url: client.serverUrl
        active: false
        onTextMessageReceived: message => client.receive(message)
        onStatusChanged: status => {
            if (status === WebSocket.Error || status === WebSocket.Closed) {
                client.reset();
                if (client.started) {
                    client.errorMessage = "Нет соединения с OBS. Проверьте WebSocket, адрес и пароль.";
                    retry.restart();
                }
            }
        }
    }
    Timer { id: retry; interval: 3000; onTriggered: { socket.active = false; socket.active = true; client.lastReply = Date.now(); } }
    Timer {
        id: pauseAlertClear
        interval: client.alertClearMs
        onTriggered: { client.pauseAlert = false; if (!client.micAlert) client.alertMessage = ""; }
    }
    Timer {
        id: micAlertClear
        interval: client.alertClearMs
        onTriggered: { client.micAlert = false; if (!client.pauseAlert) client.alertMessage = ""; }
    }
    Timer {
        id: actionWatchdog
        interval: 200
        running: client.pendingAction !== null
        repeat: true
        onTriggered: {
            if (!client.pendingAction) return;
            if (Date.now() - client.pendingAction.sent >= client.actionTimeoutMs) {
                var act = client.pendingAction;
                client.pendingAction = null;
                client.busy = false;
                for (var id in client.pending) {
                    if (client.pending[id].type === act.reqType) delete client.pending[id];
                }
                client.triggerActionAlert(act.kind, "OBS не отвечает: " + act.label);
            }
        }
    }
    Timer {
        interval: client.pollIntervalMs; running: client.connected; repeat: true
        onTriggered: {
            var now = Date.now();
            client.updateProgress(now);
            client.unresponsive = (now - client.lastReply >= client.unresponsiveTimeoutMs);
            if (now - client.lastReply > 6000) { client.reconnect(); return; }
            for (var id in client.pending) {
                if (now - client.pending[id].sent > 6000) { client.reconnect(); return; }
            }
            client.refresh();
        }
    }
    Timer {
        interval: 8000; running: client.started && !client.connected; repeat: true
        onTriggered: client.reconnect()
    }
    Component.onCompleted: { started = true; lastReply = Date.now(); socket.active = true; }
    Component.onDestruction: { started = false; socket.active = false; }
}
