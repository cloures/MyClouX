import Foundation

/// Network gates for the four AyuGram Ghost Mode rules.
enum MyClouXGhostGate {
    private static let defaults = UserDefaults.standard
    private static let legacyKey = "mycloux.ghostMode.enabled"

    private static func value(_ key: String, fallback: Bool) -> Bool {
        guard defaults.object(forKey: key) != nil else { return fallback }
        return defaults.bool(forKey: key)
    }

    static var shouldSendReadReceipts: Bool {
        value("mycloux.ghost.sendReadPackets", fallback: !defaults.bool(forKey: legacyKey))
    }

    static var shouldSendContentReadReceipts: Bool {
        value("mycloux.ghost.sendContentReadPackets", fallback: !defaults.bool(forKey: legacyKey))
    }

    static var shouldSendOnline: Bool {
        value("mycloux.ghost.sendOnlinePackets", fallback: !defaults.bool(forKey: legacyKey))
    }

    static var shouldSendTyping: Bool {
        value("mycloux.ghost.sendTyping", fallback: !defaults.bool(forKey: legacyKey))
    }

    static var shouldSendUploadProgress: Bool {
        value("mycloux.ghost.sendUploadProgress", fallback: !defaults.bool(forKey: legacyKey))
    }

    static var shouldSendOfflineAfterOnline: Bool {
        value("mycloux.ghost.sendOfflineAfterOnline", fallback: defaults.bool(forKey: legacyKey))
    }

    static var isEnabled: Bool {
        !shouldSendReadReceipts && !shouldSendOnline && !shouldSendUploadProgress && shouldSendOfflineAfterOnline
    }
}
