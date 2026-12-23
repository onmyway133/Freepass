//
//  Emoji.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

extension VaultItem.Kind {
    var emoji: String {
        switch self {
        case .login: "key"
        case .apiCredential: "robot"
        case .card: "credit_card"
        case .license: "floppy_disk"
        case .bankAccount: "bank"
        case .note: "memo"
        case .identity: "bust_in_silhouette"
        case .document: "identification_card"
        case .membership: "admission_tickets"
        case .server: "desktop_computer"
        case .wifi: "antenna_bars"
        }
    }
}

extension Vault.Icon {
    var emoji: String {
        switch self {
        case .house: "house"
        case .briefcase: "briefcase"
        case .family: "people_hugging"
        case .heart: "red_heart"
        case .star: "star"
        case .lock: "locked"
        case .shield: "shield"
        case .globe: "globe_showing_europe-africa"
        case .airplane: "airplane"
        case .car: "automobile"
        case .cart: "shopping_cart"
        case .gift: "wrapped_gift"
        case .graduation: "graduation_cap"
        case .game: "video_game"
        case .leaf: "herb"
        case .flame: "fire"
        case .bolt: "high_voltage"
        case .paw: "paw_prints"
        case .hammer: "hammer"
        case .paintbrush: "artist_palette"
        case .book: "books"
        case .money: "money_bag"
        case .bank: "bank"
        case .archive: "package"
        }
    }
}

extension MainViewModel.SidebarSelection {
    var emoji: String {
        switch self {
        case .all: "card_index_dividers"
        case .favorites: "star"
        case .expiry(.expired): "warning"
        case .expiry(.soon): "alarm_clock"
        case .expiry(.later): "calendar"
        case .agentAccess: "robot"
        case .twoFactor: "stopwatch"
        case .kind(let kind): kind.emoji
        case .folder: "file_folder"
        case .tag: "label"
        }
    }

    func color(in store: VaultStore) -> Color {
        switch self {
        case .all: .blue
        case .favorites: .yellow
        case .expiry(.expired): .red
        case .expiry(.soon): .orange
        case .expiry(.later), .agentAccess: .gray
        case .twoFactor: .green
        case .kind(let kind): kind.color
        case .folder(let id): store.folder(id: id)?.color ?? .blue
        case .tag(let tag): store.color(forTag: tag)
        }
    }
}
