import Foundation
import CryptoKit
import Security

struct Settings: Codable, Sendable {
    var address = "ws://127.0.0.1:4455"
    var microphone = "Микр/доп"
    var targetMinutes = 480
    var warningMinutes = 15
    var fontSize = 12.0
    static func load() -> Settings {
        guard let data = UserDefaults.standard.data(forKey: "settings"),
              let settings = try? JSONDecoder().decode(Settings.self, from: data) else { return Settings() }
        return settings
    }
    func save() { UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: "settings") }
}

enum ClockText {
    static func compact(_ value: Double) -> String {
        let n = max(0, Int(value.isFinite ? value : 0))
        return n < 60 ? String(format: "00:%02d", n)
            : String(format: "%02d:%02d", n / 3600, (n / 60) % 60)
    }
    static func exact(_ value: Double) -> String {
        let n = max(0, Int(value.isFinite ? value : 0))
        return String(format: "%02d:%02d:%02d", n / 3600, (n / 60) % 60, n % 60)
    }
    static func authentication(password: String, salt: String, challenge: String) -> String {
        func hash(_ text: String) -> String { Data(SHA256.hash(data: Data(text.utf8))).base64EncodedString() }
        return hash(hash(password + salt) + challenge)
    }
}

enum PasswordStore {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "local.obs.recording.mac",
         kSecAttrAccount as String: "obs-websocket"]
    }
    static func read() throws -> String {
        var q = query
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(q as CFDictionary, &result)
        if status == errSecItemNotFound { return "" }
        guard status == errSecSuccess, let data = result as? Data else { throw failure(status) }
        return String(decoding: data, as: UTF8.self)
    }
    static func save(_ password: String) throws {
        if password.isEmpty {
            let status = SecItemDelete(query as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else { throw failure(status) }
            return
        }
        let update = [kSecValueData as String: Data(password.utf8)]
        var status = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if status == errSecItemNotFound {
            var q = query
            q[kSecValueData as String] = Data(password.utf8)
            status = SecItemAdd(q as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw failure(status) }
    }
    private static func failure(_ status: OSStatus) -> NSError {
        NSError(domain: NSOSStatusErrorDomain, code: Int(status), userInfo: [NSLocalizedDescriptionKey:
            (SecCopyErrorMessageString(status, nil) as String?) ?? "Ошибка Keychain: \(status)"])
    }
}
