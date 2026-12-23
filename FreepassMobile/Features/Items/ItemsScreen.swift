//
//  ItemsScreen.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ItemsScreen: View {
    @Bindable var nav: MobileNavigation
    let selection: MainViewModel.SidebarSelection
    @Environment(VaultStore.self) private var store
    @State private var query = ""

    var body: some View {
        let items = nav.vm.items(for: selection, in: store).filter { $0.matches(query: query) }
        ItemList(nav: nav, items: items)
            .overlay {
                if items.isEmpty {
                    if !query.isEmpty {
                        NoResults(query: query)
                    } else if selection == .all {
                        EmptyVaultView(nav: nav)
                    } else {
                        EmptyState(emoji: selection.emoji, title: "Nothing here yet", message: "Items you add will show up here.")
                    }
                }
            }
            .searchable(text: $query, prompt: "Search")
            .navigationTitle(nav.vm.title(for: selection, in: store))
            .navigationBarTitleDisplayMode(nav.isSplit ? .inline : .automatic)
            .toolbar {
                if case .folder = selection { groupMenu }
                if case .tag = selection { groupMenu }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("New Item", systemImage: "plus") { nav.sheet = .newItem }
                }
            }
            .onChange(of: selection) { query = "" }
    }

    private var groupMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: "ellipsis") {
                GroupMenu(selection: selection, nav: nav)
            }
        }
    }
}

struct NoResults: View {
    let query: String

    var body: some View {
        EmptyState(emoji: "eyes", title: "No results", message: "Nothing matches “\(query)”.")
    }
}
