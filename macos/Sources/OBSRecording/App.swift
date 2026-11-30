import AppKit

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let client = OBSClient()
    private var item: NSStatusItem!
    private var statusView: StatusView!
    private var preferences: SettingsWindow!
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        // One app instance avoids duplicate controls and concurrent commands.
        if NSRunningApplication.runningApplications(withBundleIdentifier: "local.obs.recording.mac").count > 1 {
            NSApp.terminate(nil); return
        }
        item = NSStatusBar.system.statusItem(withLength: 120)
        item.autosaveName = "OBSRecording"
        statusView = StatusView(client: client, frame: NSRect(x: 0, y: 0, width: 120, height: NSStatusBar.system.thickness))
        item.view = statusView
        statusView.showMenu = { [weak self] in self?.openMenu() }
        preferences = SettingsWindow(client: client)
        client.changed = { [weak self] in
            self?.statusView.update()
            self?.preferences.update()
        }
        Task {
            do {
                let secret = try await Task.detached { try PasswordStore.read() }.value
                client.configure(Settings.load(), password: secret)
            } catch { preferences.present() }
            if UserDefaults.standard.data(forKey: "settings") == nil { preferences.present() }
        }
    }
    private func openMenu() {
        let menu = NSMenu()
        let info = NSMenuItem(title: client.summary, action: nil, keyEquivalent: "")
        info.isEnabled = false; menu.addItem(info)
        menu.addItem(.separator())
        let settings = NSMenuItem(title: "Настройки…", action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self; menu.addItem(settings)
        let reconnect = NSMenuItem(title: "Переподключиться", action: #selector(reconnect), keyEquivalent: "")
        reconnect.target = self; menu.addItem(reconnect)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Выйти из виджета", action: #selector(quit), keyEquivalent: "q")
        quit.target = self; menu.addItem(quit)
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: 0), in: statusView)
    }
    @objc private func showSettings() { preferences.present() }
    @objc private func reconnect() { client.restart() }
    @objc private func quit() { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) {
        statusView?.shutdown(); client.stop()
    }
}
