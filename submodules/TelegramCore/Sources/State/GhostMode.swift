import Foundation
import Postbox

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

    /// Keep messages deleted by others: mark them instead of removing them locally.
    public static var keepDeletedMessages: Bool {
        get { return flag("ghost_keepDeletedMessages") }
        set { UserDefaults.standard.set(newValue, forKey: "ghost_keepDeletedMessages") }
    }

    /// Do not mark stories as viewed (stories.readStories / stories.incrementStoryViews).
    public static var hideStoryViews: Bool {
        get { return flag("ghost_hideStoryViews") }
        set { UserDefaults.standard.set(newValue, forKey: "ghost_hideStoryViews") }
    }

    /// Do not mark voice / video messages as listened (messages.readMessageContents).
    public static var hideVoiceListened: Bool {
        get { return flag("ghost_hideVoiceListened") }
        set { UserDefaults.standard.set(newValue, forKey: "ghost_hideVoiceListened") }
    }

    /// Show numeric user ID in profiles.
    public static var showPeerId: Bool {
        get { return flag("ghost_showPeerId") }
        set { UserDefaults.standard.set(newValue, forKey: "ghost_showPeerId") }
    }

    /// Do not send typing / recording / uploading activity.
    public static var hideTyping: Bool {
        get { return flag("ghost_hideTyping") }
        set { UserDefaults.standard.set(newValue, forKey: "ghost_hideTyping") }
    }
}

private let ghostDeletedMarker = "🗑 удалено"

/// Instead of deleting, appends a marker to the end of the text (entity offsets stay valid).
func ghostMarkMessagesDeleted(transaction: Transaction, ids: [MessageId]) {
    for id in ids {
        transaction.updateMessage(id, update: { currentMessage in
            if currentMessage.text.hasSuffix(ghostDeletedMarker) {
                return .skip
            }
            var storeForwardInfo: StoreMessageForwardInfo?
            if let forwardInfo = currentMessage.forwardInfo {
                storeForwardInfo = StoreMessageForwardInfo(authorId: forwardInfo.author?.id, sourceId: forwardInfo.source?.id, sourceMessageId: forwardInfo.sourceMessageId, date: forwardInfo.date, authorSignature: forwardInfo.authorSignature, psaType: forwardInfo.psaType, flags: forwardInfo.flags)
            }
            let updatedText: String
            if currentMessage.text.isEmpty {
                updatedText = ghostDeletedMarker
            } else {
                updatedText = currentMessage.text + "\n" + ghostDeletedMarker
            }
            return .update(StoreMessage(id: currentMessage.id, customStableId: nil, globallyUniqueId: currentMessage.globallyUniqueId, groupingKey: currentMessage.groupingKey, threadId: currentMessage.threadId, timestamp: currentMessage.timestamp, flags: StoreMessageFlags(currentMessage.flags), tags: currentMessage.tags, globalTags: currentMessage.globalTags, localTags: currentMessage.localTags, forwardInfo: storeForwardInfo, authorId: currentMessage.author?.id, text: updatedText, attributes: currentMessage.attributes, media: currentMessage.media))
        })
    }
}
