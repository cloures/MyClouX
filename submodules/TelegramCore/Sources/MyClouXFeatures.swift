import Foundation

/// Persistent local state for MyClouX features. Telegram server-side privacy rules remain authoritative.
public enum MyClouXFeatures {
    private static let defaults = UserDefaults.standard

    public enum Key {
        public static let winterMode = "mycloux.winterMode.enabled"
        public static let ghostMode = "mycloux.ghostMode.enabled"
        public static let ghostSendReadPackets = "mycloux.ghost.sendReadPackets"
        public static let ghostSendContentReadPackets = "mycloux.ghost.sendContentReadPackets"
        public static let ghostSendOnlinePackets = "mycloux.ghost.sendOnlinePackets"
        public static let ghostSendUploadProgress = "mycloux.ghost.sendUploadProgress"
        public static let ghostSendTyping = "mycloux.ghost.sendTyping"
        public static let ghostSendOfflineAfterOnline = "mycloux.ghost.sendOfflineAfterOnline"
        public static let ghostPreview = "mycloux.ghostPreview.enabled"
        public static let amoledBlack = "mycloux.amoledBlack.enabled"
        public static let ghostPreviewRetentionDays = "mycloux.ghostPreview.retentionDays"
    }

    public static var winterModeEnabled: Bool {
        get { defaults.object(forKey: Key.winterMode) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.winterMode) }
    }

    public static var ghostModeEnabled: Bool {
        get { defaults.bool(forKey: Key.ghostMode) }
        set {
            defaults.set(newValue, forKey: Key.ghostMode)
            defaults.set(!newValue, forKey: Key.ghostSendReadPackets)
            defaults.set(!newValue, forKey: Key.ghostSendContentReadPackets)
            defaults.set(!newValue, forKey: Key.ghostSendOnlinePackets)
            defaults.set(!newValue, forKey: Key.ghostSendUploadProgress)
            defaults.set(!newValue, forKey: Key.ghostSendTyping)
            defaults.set(newValue, forKey: Key.ghostSendOfflineAfterOnline)
        }
    }


    public static var ghostHideReadReceipts: Bool {
        get { !(defaults.object(forKey: Key.ghostSendReadPackets) as? Bool ?? !ghostModeEnabled) }
        set { defaults.set(!newValue, forKey: Key.ghostSendReadPackets) }
    }

    public static var ghostHideContentReadReceipts: Bool {
        get { !(defaults.object(forKey: Key.ghostSendContentReadPackets) as? Bool ?? !ghostModeEnabled) }
        set { defaults.set(!newValue, forKey: Key.ghostSendContentReadPackets) }
    }

    public static var ghostHideOnlineStatus: Bool {
        get { !(defaults.object(forKey: Key.ghostSendOnlinePackets) as? Bool ?? !ghostModeEnabled) }
        set { defaults.set(!newValue, forKey: Key.ghostSendOnlinePackets) }
    }

    public static var ghostHideUploadProgress: Bool {
        get { !(defaults.object(forKey: Key.ghostSendUploadProgress) as? Bool ?? !ghostModeEnabled) }
        set { defaults.set(!newValue, forKey: Key.ghostSendUploadProgress) }
    }

    public static var ghostHideTyping: Bool {
        get { !(defaults.object(forKey: Key.ghostSendTyping) as? Bool ?? !ghostModeEnabled) }
        set { defaults.set(!newValue, forKey: Key.ghostSendTyping) }
    }

    public static var ghostSendOfflineFallback: Bool {
        get { defaults.object(forKey: Key.ghostSendOfflineAfterOnline) as? Bool ?? ghostModeEnabled }
        set { defaults.set(newValue, forKey: Key.ghostSendOfflineAfterOnline) }
    }

    public static var ghostPreviewEnabled: Bool {
        get { defaults.bool(forKey: Key.ghostPreview) }
        set { defaults.set(newValue, forKey: Key.ghostPreview) }
    }

    public static var amoledBlackEnabled: Bool {
        get { defaults.object(forKey: Key.amoledBlack) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.amoledBlack) }
    }

    public static var ghostPreviewRetentionDays: Int {
        get {
            let value = defaults.integer(forKey: Key.ghostPreviewRetentionDays)
            return value == 0 ? 30 : min(max(value, 1), 365)
        }
        set { defaults.set(min(max(newValue, 1), 365), forKey: Key.ghostPreviewRetentionDays) }
    }
}

/// A locally retained copy of content that the client has already received.
/// This cannot recover messages that were deleted before this device received them.
public final class GhostPreviewStore {
    public struct Entry: Codable {
        public let messageKey: String
        public let peerKey: String
        public let receivedAt: Date
        public let payload: Data

        public init(messageKey: String, peerKey: String, receivedAt: Date = Date(), payload: Data) {
            self.messageKey = messageKey
            self.peerKey = peerKey
            self.receivedAt = receivedAt
            self.payload = payload
        }
    }

    private let queue = DispatchQueue(label: "app.mycloux.ghost-preview-store")
    private let fileURL: URL
    private let maximumEntries: Int

    public init(maximumEntries: Int = 5000) {
        self.maximumEntries = max(100, maximumEntries)
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let directory = base.appendingPathComponent("MyClouX", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        self.fileURL = directory.appendingPathComponent("ghost-preview.json")
    }

    public func retain(_ entry: Entry) {
        guard MyClouXFeatures.ghostPreviewEnabled else { return }
        queue.async {
            var entries = self.readEntries()
            entries.removeAll { $0.messageKey == entry.messageKey && $0.peerKey == entry.peerKey }
            entries.append(entry)
            self.writeEntries(Array(entries.suffix(self.maximumEntries)))
        }
    }

    public func entries(peerKey: String? = nil, completion: @escaping ([Entry]) -> Void) {
        queue.async {
            let valid = self.pruned(self.readEntries())
            self.writeEntries(valid)
            let result = peerKey.map { key in valid.filter { $0.peerKey == key } } ?? valid
            DispatchQueue.main.async { completion(result) }
        }
    }

    public func removeAll(completion: (() -> Void)? = nil) {
        queue.async {
            self.writeEntries([])
            if let completion { DispatchQueue.main.async(execute: completion) }
        }
    }

    private func readEntries() -> [Entry] {
        guard let data = try? Data(contentsOf: fileURL),
              let entries = try? JSONDecoder().decode([Entry].self, from: data) else { return [] }
        return entries
    }

    private func pruned(_ entries: [Entry]) -> [Entry] {
        let cutoff = Date().addingTimeInterval(-Double(MyClouXFeatures.ghostPreviewRetentionDays) * 86400)
        return entries.filter { $0.receivedAt >= cutoff }
    }

    private func writeEntries(_ entries: [Entry]) {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        try? data.write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
    }
}

/// Parsed proxy import data. The app's existing Telegram proxy engine remains responsible
/// for connecting, testing, and switching proxies.
public enum MyClouXProxyImport {
    public enum ImportError: Error {
        case unsupportedScheme
        case missingServer
        case invalidPort
    }

    public struct Proxy: Equatable {
        public let scheme: String
        public let server: String
        public let port: Int
        public let username: String?
        public let password: String?
        public let secret: String?
    }

    public static func parse(_ value: String) throws -> Proxy {
        guard let components = URLComponents(string: value.trimmingCharacters(in: .whitespacesAndNewlines)),
              components.scheme?.lowercased() == "tg" else {
            throw ImportError.unsupportedScheme
        }
        let query = Dictionary((components.queryItems ?? []).compactMap { item -> (String, String)? in
            guard let value = item.value else { return nil }
            return (item.name.lowercased(), value)
        }, uniquingKeysWith: { first, _ in first })
        let scheme: String
        switch components.host?.lowercased() {
        case "proxy": scheme = "socks5"
        case "socks": scheme = "socks5"
        case "socks5": scheme = "socks5"
        case "mtproxy": scheme = "mtproto"
        default: throw ImportError.unsupportedScheme
        }
        guard let server = query["server"], !server.isEmpty else { throw ImportError.missingServer }
        guard let portString = query["port"], let port = Int(portString), (1...65535).contains(port) else {
            throw ImportError.invalidPort
        }
        return Proxy(
            scheme: scheme,
            server: server,
            port: port,
            username: query["user"],
            password: query["pass"],
            secret: query["secret"]
        )
    }
}
