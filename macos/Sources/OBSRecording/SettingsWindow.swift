import AppKit
import SwiftUI
import Observation

@MainActor
@Observable
final class SettingsModel {
    var address = ""
    var password = ""
    var microphone = ""
    var targetMinutes = 480
    var warningMinutes = 15
    var fontSize = 12.0
    var inputs: [String] = []
    var status = ""
    var notice = ""
    var connected = false
    var ready = false
    var saving = false
    private let client: OBSClient

    init(client: OBSClient) { self.client = client }
    func load() {
        let s = client.settings
        address = s.address; microphone = s.microphone
        targetMinutes = s.targetMinutes; warningMinutes = s.warningMinutes; fontSize = s.fontSize
        ready = false; notice = ""; update()
        Task {
            do {
                password = try await Task.detached { try PasswordStore.read() }.value
                ready = true
            } catch { notice = "Не удалось прочитать Keychain: \(error.localizedDescription)" }
        }
    }
    func update() {
        status = client.summary; connected = client.connected; inputs = client.inputs
    }
    func fetch() { client.fetchInputs() }
    func apply() {
        let text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: text), ["ws", "wss"].contains(url.scheme ?? ""), url.host != nil,
              (1...10080).contains(targetMinutes), (0...1440).contains(warningMinutes),
              (8...16).contains(fontSize) else {
            notice = "Проверьте адрес сервера и значения таймера."
            return
        }
        let config = Settings(address: text, microphone: microphone.trimmingCharacters(in: .whitespacesAndNewlines), targetMinutes: targetMinutes, warningMinutes: warningMinutes, fontSize: fontSize)
        let secret = password
        saving = true; notice = ""
        Task {
            do {
                try await Task.detached { try PasswordStore.save(secret) }.value
                config.save(); client.configure(config, password: secret)
            } catch { notice = "Не удалось сохранить пароль: \(error.localizedDescription)" }
            saving = false
        }
    }
}

@MainActor
final class SettingsWindow: NSWindowController {
    private let model: SettingsModel
    init(client: OBSClient) {
        let viewModel = SettingsModel(client: client)
        model = viewModel
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 560, height: 650), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "OBS · Запись"
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 520, height: 580)
        window.autorecalculatesKeyViewLoop = true
        window.setFrameAutosaveName("OBSRecordingSettings27")
        window.contentViewController = NSHostingController(rootView: SettingsForm(model: viewModel))
        super.init(window: window)
        window.center()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) unsupported") }
    func present() {
        if window?.isVisible != true { model.load() }
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    func update() { model.update() }
}

private struct SettingsForm: View {
    @Bindable var model: SettingsModel
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "record.circle")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(.red)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("OBS · Запись").font(.title2.weight(.semibold))
                    Text(model.status).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Circle().fill(model.connected ? Color.green : Color.secondary)
                    .frame(width: 7, height: 7).accessibilityHidden(true)
            }
            .padding(.horizontal, 24).padding(.vertical, 18)

            Form {
                Section {
                    TextField("WebSocket", text: $model.address, prompt: Text("ws://127.0.0.1:4455"))
                        .autocorrectionDisabled()
                    SecureField("Пароль", text: $model.password).disabled(!model.ready)
                    LabeledContent("Микрофон") {
                        HStack {
                            TextField("Имя источника в OBS", text: $model.microphone)
                                .labelsHidden().autocorrectionDisabled()
                            Menu {
                                ForEach(model.inputs, id: \.self) { name in
                                    Button(name) { model.microphone = name }
                                }
                                Divider()
                                Button("Обновить источники", systemImage: "arrow.clockwise") { model.fetch() }
                            } label: { Image(systemName: "list.bullet") }
                            .menuStyle(.borderlessButton)
                            .fixedSize().disabled(!model.connected)
                            .help("Выбрать источник из OBS")
                        }
                    }
                } header: { Text("Подключение") }
                  footer: { Text("Пароль хранится в Keychain. Сначала подключитесь, затем выберите микрофон из списка.") }

                Section("Таймер") {
                    Stepper(value: $model.targetMinutes, in: 1...10080) {
                        LabeledContent("Длительность, минут") {
                            TextField("Минуты", value: $model.targetMinutes, format: .number).labelsHidden().frame(width: 80)
                        }
                    }
                    Stepper(value: $model.warningMinutes, in: 0...1440) {
                        LabeledContent("Предупреждать за, минут") {
                            TextField("Минуты", value: $model.warningMinutes, format: .number).labelsHidden().frame(width: 80)
                        }
                    }
                    LabeledContent("Размер цифр") {
                        HStack {
                            Slider(value: $model.fontSize, in: 8...16, step: 1).frame(maxWidth: 140)
                            Text("\(Int(model.fontSize)) пт").monospacedDigit().frame(width: 42, alignment: .trailing)
                        }
                    }
                }
                Section {
                    Text("До первой минуты — ММ:СС, далее — ЧЧ:ММ. Точное время видно при наведении. Две строки вписываются в высоту строки меню.")
                    Text("Пауза не расходует оставшееся время. На нуле запись продолжается. Микрофон выключается только в OBS.")
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            .formStyle(.grouped)
            .disabled(model.saving)

            VStack(spacing: 10) {
                if !model.notice.isEmpty {
                    Text(model.notice).font(.caption).foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityLabel(model.notice)
                }
                HStack {
                    Label("macOS 27", systemImage: "macwindow")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    GlassSaveButton(enabled: model.ready && !model.saving, title: model.saving ? "Сохранение…" : "Сохранить и подключиться", action: model.apply)
                        .frame(width: 232, height: 38)
                }
            }
            .padding(.horizontal, 24).padding(.vertical, 16)
        }
    }
}

// macOS 27: native interactive glass and container-concentric corners.
// The material follows the system appearance and accessibility settings.
@MainActor
private final class InteractiveGlassButton: NSGlassEffectView {
    var perform: (() -> Void)?
    let button = NSButton()
    override var cornerConfiguration: NSViewCornerConfiguration? {
        .corners(radius: .containerConcentric(12))
    }
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        effectIsInteractive = true
        button.isBordered = false
        button.font = .systemFont(ofSize: 13, weight: .medium)
        button.target = self; button.action = #selector(invoke)
        button.keyEquivalent = "\r"
        button.autoresizingMask = [.width, .height]
        contentView = button
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) unsupported") }
    @objc private func invoke() { perform?() }
}

private struct GlassSaveButton: NSViewRepresentable {
    var enabled: Bool
    var title: String
    var action: () -> Void
    func makeNSView(context: Context) -> InteractiveGlassButton { InteractiveGlassButton(frame: .zero) }
    func updateNSView(_ view: InteractiveGlassButton, context: Context) {
        view.perform = action
        view.button.title = title
        view.button.isEnabled = enabled
        view.button.setAccessibilityLabel(title)
        view.alphaValue = enabled ? 1 : 0.5
        view.effectIsInteractive = enabled
    }
}
