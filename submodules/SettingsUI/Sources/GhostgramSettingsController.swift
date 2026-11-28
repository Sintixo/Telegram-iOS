import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext

private final class GhostgramSettingsControllerArguments {
    let update: (GhostgramSettingsToggle, Bool) -> Void

    init(update: @escaping (GhostgramSettingsToggle, Bool) -> Void) {
        self.update = update
    }
}

private enum GhostgramSettingsToggle: Int32 {
    case hideReadReceipts
    case hideOnline
    case hideTyping
    case hideStoryViews
    case hideVoiceListened
    case keepDeletedMessages
    case showPeerId

    var title: String {
        switch self {
        case .hideReadReceipts:
            return "Не отправлять «прочитано»"
        case .hideOnline:
            return "Скрывать «в сети»"
        case .hideTyping:
            return "Не отправлять «печатает»"
        case .hideStoryViews:
            return "Скрытый просмотр историй"
        case .hideVoiceListened:
            return "Не отмечать голосовые прослушанными"
        case .keepDeletedMessages:
            return "Сохранять удалённые сообщения"
        case .showPeerId:
            return "Показывать ID в профиле"
        }
    }

    var section: GhostgramSettingsSection {
        switch self {
        case .hideReadReceipts, .hideOnline, .hideTyping, .hideStoryViews, .hideVoiceListened:
            return .ghost
        case .keepDeletedMessages:
            return .history
        case .showPeerId:
            return .profile
        }
    }

    var value: Bool {
        switch self {
        case .hideReadReceipts:
            return GhostMode.hideReadReceipts
        case .hideOnline:
            return GhostMode.hideOnline
        case .hideTyping:
            return GhostMode.hideTyping
        case .hideStoryViews:
            return GhostMode.hideStoryViews
        case .hideVoiceListened:
            return GhostMode.hideVoiceListened
        case .keepDeletedMessages:
            return GhostMode.keepDeletedMessages
        case .showPeerId:
            return GhostMode.showPeerId
        }
    }

    func apply(_ value: Bool) {
        switch self {
        case .hideReadReceipts:
            GhostMode.hideReadReceipts = value
        case .hideOnline:
            GhostMode.hideOnline = value
        case .hideTyping:
            GhostMode.hideTyping = value
        case .hideStoryViews:
            GhostMode.hideStoryViews = value
        case .hideVoiceListened:
            GhostMode.hideVoiceListened = value
        case .keepDeletedMessages:
            GhostMode.keepDeletedMessages = value
        case .showPeerId:
            GhostMode.showPeerId = value
        }
    }
}

private enum GhostgramSettingsSection: Int32 {
    case ghost
    case history
    case profile
}

private enum GhostgramSettingsControllerEntry: ItemListNodeEntry {
    case ghostHeader
    case toggle(GhostgramSettingsToggle, Bool)
    case ghostFooter
    case historyHeader
    case historyFooter
    case profileHeader

    var section: ItemListSectionId {
        switch self {
        case .ghostHeader, .ghostFooter:
            return GhostgramSettingsSection.ghost.rawValue
        case let .toggle(kind, _):
            return kind.section.rawValue
        case .historyHeader, .historyFooter:
            return GhostgramSettingsSection.history.rawValue
        case .profileHeader:
            return GhostgramSettingsSection.profile.rawValue
        }
    }

    var stableId: Int32 {
        switch self {
        case .ghostHeader:
            return 0
        case let .toggle(kind, _):
            return (kind.section.rawValue + 1) * 100 + 10 + kind.rawValue
        case .ghostFooter:
            return 190
        case .historyHeader:
            return 200
        case .historyFooter:
            return 290
        case .profileHeader:
            return 300
        }
    }

    static func <(lhs: GhostgramSettingsControllerEntry, rhs: GhostgramSettingsControllerEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! GhostgramSettingsControllerArguments
        switch self {
        case .ghostHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "ПРИЗРАК", sectionId: self.section)
        case let .toggle(kind, value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: kind.title, value: value, sectionId: self.section, style: .blocks, updated: { value in
                arguments.update(kind, value)
            })
        case .ghostFooter:
            return ItemListTextItem(presentationData: presentationData, text: .markdown("Собеседники не увидят, что вы прочитали сообщения, были в сети, печатали, смотрели истории или слушали голосовые."), sectionId: self.section)
        case .historyHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "ИСТОРИЯ", sectionId: self.section)
        case .historyFooter:
            return ItemListTextItem(presentationData: presentationData, text: .markdown("Удалённые собеседником сообщения остаются в чате с пометкой «🗑 удалено». Работает для сообщений, загруженных до удаления."), sectionId: self.section)
        case .profileHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "ПРОФИЛЬ", sectionId: self.section)
        }
    }
}

private func ghostgramSettingsControllerEntries() -> [GhostgramSettingsControllerEntry] {
    var entries: [GhostgramSettingsControllerEntry] = []

    entries.append(.ghostHeader)
    for kind in [GhostgramSettingsToggle.hideReadReceipts, .hideOnline, .hideTyping, .hideStoryViews, .hideVoiceListened] {
        entries.append(.toggle(kind, kind.value))
    }
    entries.append(.ghostFooter)

    entries.append(.historyHeader)
    entries.append(.toggle(.keepDeletedMessages, GhostgramSettingsToggle.keepDeletedMessages.value))
    entries.append(.historyFooter)

    entries.append(.profileHeader)
    entries.append(.toggle(.showPeerId, GhostgramSettingsToggle.showPeerId.value))

    return entries
}

public func ghostgramSettingsController(context: AccountContext) -> ViewController {
    let refresh = ValuePromise<Bool>(true, ignoreRepeated: false)

    let arguments = GhostgramSettingsControllerArguments(update: { kind, value in
        kind.apply(value)
        refresh.set(true)
    })

    let signal = combineLatest(queue: .mainQueue(),
        context.sharedContext.presentationData,
        refresh.get()
    )
    |> deliverOnMainQueue
    |> map { presentationData, _ -> (ItemListControllerState, (ItemListNodeState, Any)) in
        var presentationData = presentationData

        let updatedTheme = presentationData.theme.withModalBlocksBackground()
        presentationData = presentationData.withUpdated(theme: updatedTheme)

        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text("Ghostgram"), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: ghostgramSettingsControllerEntries(), style: .blocks, animateChanges: false)

        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    controller.navigationPresentation = .modal

    return controller
}
