import Foundation

/// Personal ghost mode switches. All default to enabled.
public enum GhostMode {
    private static func flag(_ key: String) -> Bool {
        if let value = UserDefaults.standard.object(forKey: key) as? Bool {
            return value
        }
        return true
    }

    /// Do not send read receipts (messages.readHistory / channels.readHistory / secret chats).
    public static var hideReadReceipts: Bool {
        get { return flag("ghost_hideReadReceipts") }
        set { UserDefaults.standard.set(newValue, forKey: "ghost_hideReadReceipts") }
    }

    /// Always report offline status.
    public static var hideOnline: Bool {
        get { return flag("ghost_hideOnline") }
        set { UserDefaults.standard.set(newValue, forKey: "ghost_hideOnline") }
    }

    /// Do not send typing / recording / uploading activity.
    public static var hideTyping: Bool {
        get { return flag("ghost_hideTyping") }
        set { UserDefaults.standard.set(newValue, forKey: "ghost_hideTyping") }
    }
}
