//
//  ItemListView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ItemListView: View {
    @Bindable var vm: MainViewModel
    @Environment(VaultStore.self) private var store
    @ObservedObject private var settings: Settings = .shared
    @FocusState private var isFocused: Bool

    var body: some View {
        let sections = settings.listSort.sections(of: vm.visibleItems(in: store))
        let ordered = sections.flatMap(\.items)
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6, pinnedViews: [.sectionHeaders]) {
                    SummaryHeader(vm: vm, count: ordered.count)
                    ForEach(sections) { section in
                        Section {
                            ForEach(section.items) { item in
                                row(for: item)
                            }
                        } header: {
                            SectionHeader(title: section.title, count: section.items.count)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 12)
            }
            .scrollContentBackground(.hidden)
            .background { WindowBackdrop() }
            .onChange(of: vm.selectedItemID) { _, id in
                guard let id else { return }
                withAnimation(.snappy) { proxy.scrollTo(id, anchor: nil) }
            }
        }
        .overlay { emptyState(isEmpty: ordered.isEmpty) }
        .focusable()
        .focused($isFocused)
        .focusEffectDisabled()
        .onKeyPress(.downArrow) { vm.moveSelection(by: 1, in: ordered); return .handled }
        .onKeyPress(.upArrow) { vm.moveSelection(by: -1, in: ordered); return .handled }
        .onDeleteCommand { deleteSelected() }
        .navigationTitle(vm.title(in: store))
        .navigationSubtitle(ordered.count == 1 ? "1 item" : "\(ordered.count) items")
        .toolbar { toolbarContent }
        .animation(.snappy(duration: 0.25), value: ordered.map(\.id))
    }

    private func row(for item: VaultItem) -> some View {
        ItemRow(
            item: item,
            folderName: store.folder(id: item.folderID)?.name,
            vault: vm.vaultID == nil && store.vaults.count > 1 ? store.vault(id: item.vaultID) : nil,
            isSelected: vm.selectedItemID == item.id
        )
        .id(item.id)
        .onTapGesture {
            vm.selectedItemID = item.id
            isFocused = true
        }
        .simultaneousGesture(TapGesture(count: 2).onEnded { vm.startEdit(item) })
        .contextMenu { ItemContextMenu(item: item, vm: vm) }
        .draggable(ItemDragPayload(id: item.id))
    }

    @ViewBuilder
    private func emptyState(isEmpty: Bool) -> some View {
        if isEmpty {
            if !vm.searchText.isEmpty {
                ContentUnavailableView.search(text: vm.searchText)
            } else {
                EmptyListView(vm: vm)
            }
        }
    }

    private var toolbarContent: some ToolbarContent {
        Group {
            ToolbarItem(placement: .automatic) {
                Menu {
                    Picker("Sort By", selection: $settings.listSort) {
                        ForEach(ItemSort.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.inline)
                } label: {
                    Label("Sort", systemSymbol: .arrowUpArrowDown)
                }
                .help("Sort and group")
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Menu {
                        ForEach(VaultItem.Kind.allCases) { kind in
                            Button {
                                vm.startNew(kind: kind)
                            } label: {
                                Label(kind.title, systemSymbol: kind.symbol)
                            }
                        }
                    } label: {
                        Label("New Item", systemSymbol: .plusSquare)
                    }
                    Button("New Folder…", systemSymbol: .folderBadgePlus) {
                        vm.showsNewFolder = true
                    }
                    Button("New Tag…", systemSymbol: .tag) {
                        vm.showsNewTag = true
                    }
                    .disabled(vm.selectedItemID == nil)
                } label: {
                    Label("New", systemSymbol: .plus)
                } primaryAction: {
                    vm.startNew(kind: vm.defaultNewKind)
                }
                .help("New Item (⌘N). More in the menu.")
            }
        }
    }

    private func deleteSelected() {
        guard let id = vm.selectedItemID, let item = store.item(id: id) else { return }
        vm.requestDelete(item)
    }
}
