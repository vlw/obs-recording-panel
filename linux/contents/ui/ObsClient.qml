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

    function reset() {
        connected = false; recordKnown = false; micKnown = false; busy = false; pending = ({});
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
        busy = true; errorMessage = "";
        request(paused ? "ResumeRecord" : "PauseRecord");
    }
    function toggleMicrophone() {
        if (!connected || !micKnown || busy) return;
        busy = true; errorMessage = "";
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
            connected = true; lastReply = Date.now(); errorMessage = "";
            refresh(); request("GetInputList");
        } else if (msg.op === 5) {
            if (d.eventType === "RecordStateChanged") request("GetRecordStatus");
            if (d.eventType === "InputMuteStateChanged" && d.eventData.inputName === microphone) {
                muted = d.eventData.inputMuted; micKnown = true;
            }
            if (["InputCreated","InputRemoved","InputNameChanged","CurrentSceneCollectionChanged"].indexOf(d.eventType) >= 0) {
                micKnown = false; request("GetInputList"); refresh();
            }
        } else if (msg.op === 7) {
            var req = pending[d.requestId];
            if (!req) return;
            delete pending[d.requestId]; lastReply = Date.now();
            var type = req.type, data = d.responseData || {};
            var action = ["PauseRecord","ResumeRecord","SetInputMute"].indexOf(type) >= 0;
            if (action) busy = false;
            if (!d.requestStatus.result) {
                if (type === "GetInputMute") micKnown = false;
                if (type === "GetRecordStatus") recordKnown = false;
                errorMessage = (type === "GetInputMute" ? "Проверьте имя микрофона. " : "") + (d.requestStatus.comment || "Ошибка OBS") + " (" + d.requestStatus.code + ")";
                return;
            }
            if (type === "GetRecordStatus") {
                recordKnown = true; recording = data.outputActive; paused = data.outputPaused;
                duration = data.outputDuration / 1000;
            } else if (type === "GetInputMute" && req.microphone === microphone) {
                muted = data.inputMuted; micKnown = true;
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
        interval: 1000; running: client.connected; repeat: true
        onTriggered: {
            if (Date.now() - client.lastReply > 6000) { client.reconnect(); return; }
            for (var id in client.pending) {
                if (Date.now() - client.pending[id].sent > 6000) { client.reconnect(); return; }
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
