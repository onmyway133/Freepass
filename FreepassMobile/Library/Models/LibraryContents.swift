//
//  LibraryContents.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct LibraryContents {
    struct Entry: Identifiable {
        let selection: MainViewModel.SidebarSelection
        let title: String
        let emoji: String
        let color: Color
        let count: Int

        var id: MainViewModel.SidebarSelection { selection }
    }

    let main: [Entry]
    let kinds: [Entry]
    let folders: [Entry]
    let tags: [Entry]

    init(vm: MainViewModel, store: VaultStore) {
        func entry(_ selection: MainViewModel.SidebarSelection) -> Entry {
            Entry(
                selection: selection,
                title: vm.title(for: selection, in: store),
                emoji: selection.emoji,
                color: selection.color(in: store),
                count: vm.items(for: selection, in: store).count
            )
        }
        main = [entry(.all), entry(.favorites)]
            + [.expiry(.expired), .expiry(.soon)].map(entry).filter { $0.count > 0 }
        kinds = VaultItem.Kind.allCases.map { entry(.kind($0)) }.filter { $0.count > 0 }
        folders = store.folders(in: vm.vaultID).map { entry(.folder($0.id)) }
        tags = store.tagCounts(in: store.items(in: vm.vaultID)).map { entry(.tag($0.tag)) }
    }
}
