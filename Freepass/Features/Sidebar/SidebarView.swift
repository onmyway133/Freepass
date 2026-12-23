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

    var body: some View {
        List(selection: $vm.sidebar) {
            librarySection
            expirySection
            kindsSection
            foldersSection
            tagsSection
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom, spacing: 0) { StorageStatusView() }
    }

    private var librarySection: some View {
        Section {
            row("All Items", .squareGrid2x2, .gray, count: items.count, tag: .all)
            row("Favorites", .starFill, .yellow, count: items.filter(\.isFavorite).count, tag: .favorites)
                .dropDestination(for: ItemDragPayload.self) { payloads, _ in
                    _ = update(payloads) { $0.isFavorite = true }
                }
            if Edition.supportsAgents {
                row("Agent Access", .cpu, .cyan, count: items.filter(\.allowsAgentAccess).count, tag: .agentAccess)
            }
            let twoFactorCount = items.filter { $0.oneTimePassword != nil }.count
            if twoFactorCount > 0 {
                row("Two-Factor", .clockBadgeCheckmark, .green, count: twoFactorCount, tag: .twoFactor)
            }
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
                row(folder.name, .folderFill, folder.color,
                    count: items.filter { $0.folderID == folder.id }.count, tag: .folder(folder.id))
                    .dropDestination(for: ItemDragPayload.self) { payloads, _ in
                        update(payloads) { $0.folderID = folder.id }
                    }
                    .contextMenu {
                        Button("Edit Folder…", systemSymbol: .pencil) { vm.groupEditor = .folder(folder) }
                        Divider()
                        Button("Delete Folder", systemSymbol: .trash, role: .destructive) {
                            if vm.sidebar == .folder(folder.id) { vm.sidebar = .all }
                            Task { await store.deleteFolder(folder) }
                        }
                    }
            }
        } header: {
            Text("Folders")
        }
    }

    @ViewBuilder
    private var tagsSection: some View {
        let tags = store.tagCounts(in: items)
        if !tags.isEmpty {
            Section("Tags") {
                ForEach(tags, id: \.tag) { entry in
                    tagRow(entry.tag, count: entry.count)
                        .dropDestination(for: ItemDragPayload.self) { payloads, _ in
                            update(payloads) { $0.tags.append(entry.tag) }
                        }
                        .contextMenu {
                            Button("Edit Tag…", systemSymbol: .pencil) { vm.groupEditor = .tag(entry.tag) }
                            Divider()
                            Button("Delete Tag", systemSymbol: .trash, role: .destructive) {
                                if vm.sidebar == .tag(entry.tag) { vm.sidebar = .all }
                                Task { await store.deleteTag(entry.tag) }
                            }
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
            rowTitle(title, count: count, highlight: highlight)
        } icon: {
            IconBadge(symbol: symbol, color: color)
        }
        .tag(tag)
    }

    private func tagRow(_ name: String, count: Int) -> some View {
        Label {
            rowTitle(name, count: count)
        } icon: {
            Circle()
                .fill(store.color(forTag: name))
                .frame(width: 12, height: 12)
                .frame(width: 20, height: 20)
                .accessibilityHidden(true)
        }
        .tag(MainViewModel.SidebarSelection.tag(name))
    }

    private func rowTitle(_ title: String, count: Int, highlight: Color? = nil) -> some View {
        HStack {
            Text(title).lineLimit(1)
            Spacer()
            if count > 0 {
                CountPill(count: count, highlight: highlight)
            }
        }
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
