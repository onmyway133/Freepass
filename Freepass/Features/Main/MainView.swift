//
//  MainView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct MainView: View {
    @Environment(VaultStore.self) private var store
    @State private var vm = MainViewModel()

    var body: some View {
        NavigationSplitView {
            SidebarView(vm: vm)
                .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 300)
        } content: {
            ItemListView(vm: vm)
                .navigationSplitViewColumnWidth(min: 260, ideal: 320, max: 420)
        } detail: {
            detail
        }
        .searchable(text: $vm.searchText, placement: .sidebar, prompt: "Search")
        .sheet(item: $vm.editor) { request in
            ItemEditorView(item: request.item, isNew: request.isNew) { saved in
                vm.selectedItemID = saved.id
            }
        }
        .overlay(alignment: .bottom) { CopyToast() }
        .focusedSceneValue(\.mainViewModel, vm)
        #if DEBUG
        .task { SnapshotDriver.run(vm: vm) }
        #endif
    }

    @ViewBuilder
    private var detail: some View {
        if let id = vm.selectedItemID, let item = store.item(id: id) {
            ItemDetailView(item: item, vm: vm)
                .id(item.id)
        } else {
            ContentUnavailableView(
                "No Item Selected",
                systemSymbol: .lockShield,
                description: Text("Choose an item, or press ⌘N to add one.")
            )
        }
    }
}

extension FocusedValues {
    @Entry var mainViewModel: MainViewModel?
}
