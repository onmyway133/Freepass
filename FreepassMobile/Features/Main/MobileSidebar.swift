//
//  MobileSidebar.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct MobileSidebar: View {
    @Bindable var nav: MobileNavigation
    @Environment(VaultStore.self) private var store
    @Environment(LockService.self) private var lock

    private enum Row: Hashable {
        case browse(MainViewModel.SidebarSelection)
        case tool(MobileNavigation.Section)
    }

    var body: some View {
        let library = LibraryContents(vm: nav.vm, store: store)
        List(selection: selection) {
            if store.isDemo {
                SandboxBanner()
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            Section {
                rows(library.main)
            }
            Section("Tools") {
                tool("Codes", "stopwatch", .codes)
                tool("Generator", "game_die", .generator)
                tool("Settings", "gear", .settings)
            }
            if !library.kinds.isEmpty {
                Section("Categories") { rows(library.kinds) }
            }
            if !library.folders.isEmpty {
                Section("Folders") { rows(library.folders) }
            }
            if !library.tags.isEmpty {
                Section("Tags") { rows(library.tags) }
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Freepass")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) { VaultSwitcher(nav: nav) }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Lock", systemImage: "lock") { lock.lock() }
            }
        }
    }

    private var selection: Binding<Row?> {
        Binding {
            nav.section == .vault ? .browse(nav.vm.sidebar ?? .all) : .tool(nav.section)
        } set: { row in
            switch row {
            case .browse(let selection):
                nav.section = .vault
                nav.vm.sidebar = selection
            case .tool(let section):
                nav.section = section
            case nil:
                break
            }
        }
    }

    private func rows(_ entries: [LibraryContents.Entry]) -> some View {
        ForEach(entries) { entry in
            label(entry.title, entry.emoji, count: entry.count)
                .tag(Row.browse(entry.selection))
                .contextMenu { GroupMenu(selection: entry.selection, nav: nav) }
        }
    }

    private func tool(_ title: String, _ emoji: String, _ section: MobileNavigation.Section) -> some View {
        label(title, emoji, count: nil).tag(Row.tool(section))
    }

    private func label(_ title: String, _ emoji: String, count: Int?) -> some View {
        HStack(spacing: 12) {
            FluentEmoji(emoji, size: 26)
            Text(title)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 8)
            if let count {
                Text(count, format: .number)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
