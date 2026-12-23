//
//  ItemScreen.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ItemScreen: View {
    let nav: MobileNavigation
    let id: VaultItem.ID
    @Environment(VaultStore.self) private var store

    var body: some View {
        if let item = store.item(id: id) {
            ItemDetail(item: item, nav: nav)
        } else {
            EmptyState(emoji: "eyes", title: "Item not found", message: "It may have been deleted on another device.")
        }
    }
}
