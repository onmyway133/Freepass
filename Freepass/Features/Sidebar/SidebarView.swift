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
            expirySection
            kindsSection
            foldersSection
            tagsSection
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .top, spacing: 0) { SidebarHeader(vm: vm) }
        .safeAreaInset(edge: .bottom, spacing: 0) { StorageStatusView() }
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
            row("All Items", .squareGrid2x2, .gray, count: items.count, tag: .all)
            row("Favorites", .starFill, .yellow, count: items.filter(\.isFavorite).count, tag: .favorites)
                .dropDestination(for: ItemDragPayload.self) { payloads, _ in
                    _ = update(payloads) { $0.isFavorite = true }
                }
            row("Agent Access", .cpu, .purple, count: items.filter(\.allowsAgentAccess).count, tag: .agentAccess)
        }
    }

    @ViewBuilder
    private var expirySection: some View {
        let now = Date.now
        let counts = Dictionary(grouping: items.compactMap { $0.expiryBucket(now: now) }, by: { $0 }).mapValues(\.count)
        if !counts.isEmpty {
            Section("Expiry") {
                ForEach(VaultItem.ExpiryBucket.allCases) { bucket in
                    row(bucket.title, bucket.symbol, bucket.color, count: counts[bucket] ?? 0, tag: .expiry(bucket),
                        highlight: bucket.highlight(count: counts[bucket] ?? 0))
                }
            }
        }
    }

    private var kindsSection: some View {
        Section("Categories") {
            ForEach(VaultItem.Kind.allCases.filter { kind in
                vm.sidebar == .kind(kind) || items.contains { $0.kind == kind }
            }) { kind in
                row(kind.pluralTitle, kind.symbol, kind.color,
                    count: items.filter { $0.kind == kind }.count, tag: .kind(kind))
            }
        }
    }

    private var foldersSection: some View {
        Section {
            ForEach(store.folders(in: vm.vaultID)) { folder in
                row(folder.name, .folderFill, .blue,
                    count: items.filter { $0.folderID == folder.id }.count, tag: .folder(folder.id))
                    .dropDestination(for: ItemDragPayload.self) { payloads, _ in
                        update(payloads) { $0.folderID = folder.id }
                    }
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
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.mini)
                .help("New Folder")
                .accessibilityLabel("New Folder")
            }
        }
    }

    @ViewBuilder
    private var tagsSection: some View {
        let tags = VaultStore.tagCounts(of: items)
        if !tags.isEmpty {
            Section("Tags") {
                ForEach(tags, id: \.tag) { entry in
                    row(entry.tag, .tagFill, .pink, count: entry.count, tag: .tag(entry.tag))
                        .dropDestination(for: ItemDragPayload.self) { payloads, _ in
                            update(payloads) { $0.tags.append(entry.tag) }
                        }
                }
            }
        }
    }

    private var items: [VaultItem] {
        store.items(in: vm.vaultID)
    }

    private func row(
        _ title: String, _ symbol: SFSymbol, _ color: Color, count: Int, tag: MainViewModel.SidebarSelection, highlight: Color? = nil
    ) -> some View {
        Label {
            HStack {
                Text(title).lineLimit(1)
                Spacer()
                if count > 0 {
                    CountPill(count: count, highlight: highlight)
                }
            }
        } icon: {
            IconBadge(symbol: symbol, color: color)
        }
        .tag(tag)
    }

    @discardableResult
    private func update(_ payloads: [ItemDragPayload], change: @escaping (inout VaultItem) -> Void) -> Bool {
        let items = payloads.compactMap { store.item(id: $0.id) }
        guard !items.isEmpty else { return false }
        Task {
            for var item in items {
                change(&item)
                await store.save(item)
            }
        }
        return true
    }

    private var renameBinding: Binding<Bool> {
        Binding(get: { folderToRename != nil }, set: { if !$0 { folderToRename = nil } })
    }

    private func createFolder() {
        let name = folderName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        var folder = Folder(name: name)
        if let vaultID = vm.vaultID, vaultID != Vault.defaultID { folder.vaultID = vaultID }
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

extension VaultItem.ExpiryBucket {
    var symbol: SFSymbol {
        switch self {
        case .expired: .exclamationmarkTriangleFill
        case .soon: .alarmFill
        case .later: .calendar
        }
    }

    var color: Color {
        switch self {
        case .expired: .red
        case .soon: .orange
        case .later: .gray
        }
    }

    func highlight(count: Int) -> Color? {
        guard count > 0 else { return nil }
        switch self {
        case .expired: return .red
        case .soon: return .orange
        case .later: return nil
        }
    }
}

struct CountPill: View {
    let count: Int
    var highlight: Color?

    var body: some View {
        Text(count, format: .number)
            .font(.caption.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(highlight == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.white))
            .padding(.horizontal, 7)
            .frame(minWidth: 22, minHeight: 18)
            .background(highlight.map(AnyShapeStyle.init) ?? AnyShapeStyle(.quaternary.opacity(0.7)), in: .capsule)
    }
}

struct SidebarHeader: View {
    @Bindable var vm: MainViewModel
    @Environment(VaultStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemSymbol: symbol)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 22, height: 22)
                    .background(color.gradient, in: .rect(cornerRadius: 6, style: .continuous))
                Text(title)
                    .font(.headline)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            Button {
                vm.startNew(kind: vm.defaultNewKind)
            } label: {
                HStack(spacing: 8) {
                    Image(systemSymbol: .plus)
                        .fontWeight(.bold)
                    Text("New Item")
                        .fontWeight(.semibold)
                    Spacer(minLength: 4)
                    Text("⌘N")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.white.opacity(0.22), in: .rect(cornerRadius: 5))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(Color.accentColor.gradient, in: .capsule)
                .shadow(color: .accentColor.opacity(0.3), radius: 6, y: 3)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .help("New Item (⌘N)")
        }
        .padding(.horizontal, 14)
        .padding(.top, 4)
        .padding(.bottom, 8)
    }

    private var vault: Vault? {
        vm.vaultID.flatMap { store.vault(id: $0) }
    }

    private var title: String { vault?.name ?? "All Vaults" }
    private var symbol: SFSymbol { vault?.icon.symbol ?? .squareStack3dUpFill }
    private var color: Color { vault?.tint.color ?? .gray }
}
