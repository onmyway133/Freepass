//
//  SidebarView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct SidebarView: View {
    @Bindable var vm: MainViewModel
    @Environment(VaultStore.self) private var store
    @State private var folderToRename: Folder?
    @State private var folderName = ""
    @State private var showsNewFolder = false

    var body: some View {
        List(selection: $vm.sidebar) {
            librarySection
            kindsSection
            foldersSection
            tagsSection
        }
        .listStyle(.sidebar)
        .alert("New Folder", isPresented: $showsNewFolder) {
            TextField("Name", text: $folderName)
            Button("Create") { createFolder() }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Rename Folder", isPresented: renameBinding) {
            TextField("Name", text: $folderName)
            Button("Rename") { renameFolder() }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var librarySection: some View {
        Section {
            row("All Items", .squareGrid2x2, .gray, count: store.items.count, tag: .all)
            row("Favorites", .starFill, .yellow, count: store.items.filter(\.isFavorite).count, tag: .favorites)
            row("Expiring", .hourglass, .red, count: expiringCount, tag: .expiring)
            row("Agent Access", .cpu, .purple, count: store.items.filter(\.allowsAgentAccess).count, tag: .agentAccess)
        }
    }

    private var kindsSection: some View {
        Section("Categories") {
            ForEach(VaultItem.Kind.allCases) { kind in
                row(kind.pluralTitle, kind.symbol, kind.color,
                    count: store.items.filter { $0.kind == kind }.count, tag: .kind(kind))
            }
        }
    }

    private var foldersSection: some View {
        Section {
            ForEach(store.folders) { folder in
                row(folder.name, .folderFill, .blue,
                    count: store.items.filter { $0.folderID == folder.id }.count, tag: .folder(folder.id))
                    .contextMenu {
                        Button("Rename…") {
                            folderName = folder.name
                            folderToRename = folder
                        }
                        Button("Delete Folder", role: .destructive) {
                            if vm.sidebar == .folder(folder.id) { vm.sidebar = .all }
                            Task { await store.deleteFolder(folder) }
                        }
                    }
            }
        } header: {
            HStack {
                Text("Folders")
                Spacer()
                Button {
                    folderName = ""
                    showsNewFolder = true
                } label: {
                    Image(systemSymbol: .plus)
                }
                .buttonStyle(.borderless)
                .help("New Folder")
                .accessibilityLabel("New Folder")
            }
        }
    }

    @ViewBuilder
    private var tagsSection: some View {
        let tags = store.tagCounts
        if !tags.isEmpty {
            Section("Tags") {
                ForEach(tags, id: \.tag) { entry in
                    row(entry.tag, .tagFill, .pink, count: entry.count, tag: .tag(entry.tag))
                }
            }
        }
    }

    private var expiringCount: Int {
        store.items.filter {
            switch $0.expiryStatus() {
            case .expired, .expiringSoon: true
            case .none, .valid: false
            }
        }.count
    }

    private func row(
        _ title: String, _ symbol: SFSymbol, _ color: Color, count: Int, tag: MainViewModel.SidebarSelection
    ) -> some View {
        Label {
            HStack {
                Text(title).lineLimit(1)
                Spacer()
                if count > 0 {
                    Text(count, format: .number)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        } icon: {
            IconBadge(symbol: symbol, color: color)
        }
        .tag(tag)
    }

    private var renameBinding: Binding<Bool> {
        Binding(get: { folderToRename != nil }, set: { if !$0 { folderToRename = nil } })
    }

    private func createFolder() {
        let name = folderName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        let folder = Folder(name: name)
        Task {
            if await store.saveFolder(folder) { vm.sidebar = .folder(folder.id) }
        }
    }

    private func renameFolder() {
        let name = folderName.trimmingCharacters(in: .whitespaces)
        guard var folder = folderToRename, !name.isEmpty else { return }
        folder.name = name
        Task { await store.saveFolder(folder) }
    }
}
