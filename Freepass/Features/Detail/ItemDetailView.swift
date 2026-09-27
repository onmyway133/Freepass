//
//  ItemDetailView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ItemDetailView: View {
    let item: VaultItem
    @Bindable var vm: MainViewModel
    @Environment(VaultStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HeroHeader(
                    item: item,
                    folderName: store.folder(id: item.folderID)?.name,
                    vault: store.vaults.count > 1 ? store.vault(id: item.vaultID) : nil
                )
                if item.expiresAt != nil || item.allowsAgentAccess {
                    StatusCards(item: item)
                }
                fieldsCard
                customFieldsCard
                notesCard
                MetadataFooter(item: item)
            }
            .padding(24)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .toolbar { toolbarContent }
    }

    @ViewBuilder
    private var fieldsCard: some View {
        let sections = item.kind.fieldSections
            .map { (title: $0.title, specs: $0.specs.filter { !item[$0.key].isEmpty }) }
            .filter { !$0.specs.isEmpty }
        ForEach(sections, id: \.title) { section in
            DetailCard(title: sections.count > 1 ? section.title : nil) {
                ForEach(Array(section.specs.enumerated()), id: \.element.id) { index, spec in
                    if index > 0 { Divider().padding(.leading, 44) }
                    FieldRow(label: spec.label, value: item[spec.key], style: spec.style)
                }
            }
        }
    }

    @ViewBuilder
    private var customFieldsCard: some View {
        if !item.customFields.isEmpty {
            DetailCard(title: "More Fields") {
                ForEach(Array(item.customFields.enumerated()), id: \.element.id) { index, field in
                    if index > 0 { Divider().padding(.leading, 44) }
                    FieldRow(label: field.label, value: field.value, style: field.isSecret ? .password : .text)
                }
            }
        }
    }

    @ViewBuilder
    private var notesCard: some View {
        if !item.notes.isEmpty {
            DetailCard(title: item.kind == .note ? nil : "Notes") {
                Text(item.notes)
                    .textSelection(.enabled)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
            }
        }
    }

    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                Task { await store.toggleFavorite(item) }
            } label: {
                Label("Favorite", systemSymbol: item.isFavorite ? .starFill : .star)
            }
            .help(item.isFavorite ? "Remove from Favorites" : "Add to Favorites")
            Button {
                vm.startEdit(item)
            } label: {
                Label("Edit", systemSymbol: .pencil)
            }
            .keyboardShortcut("e", modifiers: .command)
            .help("Edit (⌘E)")
            Button(role: .destructive) {
                vm.requestDelete(item)
            } label: {
                Label("Delete", systemSymbol: .trash)
            }
            .help("Delete")
        }
    }
}

struct DetailCard<Content: View>: View {
    var title: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .padding(.leading, 4)
            }
            VStack(spacing: 0) { content }
                .background(.background.secondary, in: .rect(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(.separator.opacity(0.5), lineWidth: 0.5)
                }
        }
    }
}
