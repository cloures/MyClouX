import Foundation

/// MyClouX Ghost Mode network gates, adapted for TelegramCore.
/// Feature semantics are inspired by AyuGram4A and the AyuGram-iOS port.
enum MyClouXGhostGate {
    private static let key = "mycloux.ghostMode.enabled"

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: key)
    }

    /// When Ghost Mode is active, avoid sending a read receipt to Telegram.
    static var shouldSendReadReceipts: Bool {
        !isEnabled
    }

    /// AyuGram-style immediate offline packet when the client would otherwise go online.
    static var shouldSendOfflineAfterOnline: Bool {
        isEnabled
    }
}
