//
//  SearchScreen.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct SearchScreen: View {
    @Bindable var nav: MobileNavigation
    @Environment(VaultStore.self) private var store

    var body: some View {
        @Bindable var vm = nav.vm
        let query = vm.searchText
        let results = query.isEmpty ? [] : store.items.filter { $0.matches(query: query) }
        ItemList(nav: nav, items: results)
            .overlay {
                if query.isEmpty {
                    EmptyState(
                        emoji: "magnifying_glass_tilted_left", title: "Search every vault",
                        message: "Look for a name, username, website, tag or note."
                    )
                } else if results.isEmpty {
                    NoResults(query: query)
                }
            }
            .navigationTitle("Search")
            .searchable(text: $vm.searchText, prompt: "Search")
    }
}
