import Foundation

@MainActor
final class OBSClient {
    var changed: (() -> Void)?
    private(set) var settings = Settings.load()
    private(set) var connected = false
    private(set) var recordKnown = false
    private(set) var recording = false
    private(set) var paused = false
    private(set) var duration = 0.0
    private(set) var micKnown = false
    private(set) var muted = true
    private(set) var busy = false
    private(set) var error = "Подключение к OBS…"
    private(set) var inputs: [String] = []
    private var password = ""
    private var socket: URLSessionWebSocketTask?
    private var worker: Task<Void, Never>?
    private var poller: Task<Void, Never>?
    private var generation = UUID()
    private var lastReply = Date()
    private struct Pending { let type: String; let sent: Date }
    private var pending: [String: Pending] = [:]
    var remaining: Double { max(0, Double(settings.targetMinutes * 60) - duration) }
    var canPause: Bool { connected && recordKnown && recording && !busy }
    var canMute: Bool { connected && micKnown && !busy }
    var summary: String {
        if !error.isEmpty { return error }
        if !connected { return "Нет соединения с OBS" }
        return recording ? (paused ? "Запись на паузе" : "Идёт запись") : "Запись не идёт"
    }
    var details: String {
        "\(summary)\nЗаписано: \(ClockText.exact(duration))\nОсталось: \(ClockText.exact(remaining))\n\(settings.microphone): \(micKnown ? (muted ? "выключен" : "включён") : "недоступен")"
    }
    func configure(_ config: Settings, password: String) {
        self.settings = config; self.password = password
        restart()
    }
    func stop() {
        generation = UUID()
        worker?.cancel(); poller?.cancel()
        worker = nil; poller = nil
        socket?.cancel(with: .goingAway, reason: nil); socket = nil
        clear()
    }
    private func clear() {
        connected = false; recordKnown = false; micKnown = false; busy = false
        pending.removeAll(); inputs = []
        changed?()
    }
    func restart() {
        stop()
        let token = generation
        guard let url = URL(string: settings.address), ["ws", "wss"].contains(url.scheme ?? ""), url.host != nil else {
            error = "Неверный адрес WebSocket"; changed?(); return
        }
        error = "Подключение к OBS…"; changed?()
        worker = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled && self.generation == token {
                let task = URLSession.shared.webSocketTask(with: url)
                self.socket = task; self.lastReply = Date(); task.resume()
                self.poller = Task { [weak self] in
                    while !Task.isCancelled {
                        do { try await Task.sleep(nanoseconds: 1_000_000_000) } catch { return }
                        guard let self, self.generation == token else { return }
                        if Date().timeIntervalSince(self.lastReply) > 8 || self.pending.values.contains(where: { Date().timeIntervalSince($0.sent) > 6 }) {
                            task.cancel(with: .goingAway, reason: nil); return
                        }
                        if self.connected { self.refresh() }
                    }
                }
                do {
                    while !Task.isCancelled && self.generation == token {
                        let message = try await task.receive()
                        guard self.generation == token else { return }
                        let data: Data
                        switch message {
                        case .string(let text): data = Data(text.utf8)
                        case .data(let bytes): data = bytes
                        @unknown default: continue
                        }
                        try self.receive(data)
                    }
                } catch {
                    guard self.generation == token, !Task.isCancelled else { return }
                    self.error = "Нет соединения с OBS. Проверьте сервер WebSocket, адрес и пароль."
                }
                self.poller?.cancel(); task.cancel(with: .goingAway, reason: nil)
                self.socket = nil; self.clear()
                do { try await Task.sleep(nanoseconds: 3_000_000_000) } catch { return }
            }
        }
    }
    private func send(_ object: [String: Any]) {
        guard let socket, let data = try? JSONSerialization.data(withJSONObject: object),
              let text = String(data: data, encoding: .utf8) else { return }
        Task { [weak self] in
            do { try await socket.send(.string(text)) }
            catch { if self?.socket === socket { socket.cancel(with: .goingAway, reason: nil) } }
        }
    }
    private func request(_ type: String, _ data: [String: Any] = [:]) {
        guard connected, !pending.values.contains(where: { $0.type == type }) else { return }
        let id = UUID().uuidString
        pending[id] = Pending(type: type, sent: Date())
        send(["op": 6, "d": ["requestType": type, "requestId": id, "requestData": data]])
    }
    func refresh() {
        request("GetRecordStatus")
        if !settings.microphone.isEmpty { request("GetInputMute", ["inputName": settings.microphone]) }
    }
    func fetchInputs() { request("GetInputList") }
    func pauseOrResume() {
        guard canPause else { return }
        busy = true; error = ""; changed?()
        request(paused ? "ResumeRecord" : "PauseRecord")
    }
    func toggleMicrophone() {
        guard canMute else { return }
        busy = true; error = ""; changed?()
        request("SetInputMute", ["inputName": settings.microphone, "inputMuted": !muted])
    }
    private func receive(_ bytes: Data) throws {
        guard let message = try JSONSerialization.jsonObject(with: bytes) as? [String: Any],
              let op = message["op"] as? Int, let d = message["d"] as? [String: Any] else { return }
        defer { changed?() }
        switch op {
        case 0:
            var identify: [String: Any] = ["rpcVersion": 1, "eventSubscriptions": 78]
            if let auth = d["authentication"] as? [String: String], let salt = auth["salt"], let challenge = auth["challenge"] {
                identify["authentication"] = ClockText.authentication(password: password, salt: salt, challenge: challenge)
            }
            send(["op": 1, "d": identify])
        case 2:
            connected = true; lastReply = Date(); error = ""
            refresh(); fetchInputs()
        case 5:
            let type = d["eventType"] as? String ?? ""
            let event = d["eventData"] as? [String: Any] ?? [:]
            if type == "RecordStateChanged" { request("GetRecordStatus") }
            if type == "InputMuteStateChanged", event["inputName"] as? String == settings.microphone,
               let value = event["inputMuted"] as? Bool { muted = value; micKnown = true }
            if ["InputCreated", "InputRemoved", "InputNameChanged", "CurrentSceneCollectionChanged"].contains(type) {
                micKnown = false; fetchInputs(); refresh()
            }
        case 7:
            guard let id = d["requestId"] as? String, let request = pending.removeValue(forKey: id),
                  let status = d["requestStatus"] as? [String: Any] else { return }
            lastReply = Date()
            let action = ["PauseRecord", "ResumeRecord", "SetInputMute"].contains(request.type)
            if action { busy = false }
            guard status["result"] as? Bool == true else {
                if request.type == "GetInputMute" { micKnown = false }
                if request.type == "GetRecordStatus" { recordKnown = false }
                error = (request.type == "GetInputMute" ? "Проверьте имя микрофона. " : "") + (status["comment"] as? String ?? "Ошибка OBS")
                return
            }
            let data = d["responseData"] as? [String: Any] ?? [:]
            switch request.type {
            case "GetRecordStatus":
                guard let active = data["outputActive"] as? Bool, let isPaused = data["outputPaused"] as? Bool,
                      let milliseconds = data["outputDuration"] as? Double else { recordKnown = false; return }
                recordKnown = true; recording = active; paused = isPaused; duration = milliseconds / 1000
            case "GetInputMute":
                if let value = data["inputMuted"] as? Bool { muted = value; micKnown = true }
            case "GetInputList":
                inputs = (data["inputs"] as? [[String: Any]] ?? []).compactMap { $0["inputName"] as? String }.sorted()
            default: break
            }
            if action { refresh() }
        default: break
        }
    }
}
