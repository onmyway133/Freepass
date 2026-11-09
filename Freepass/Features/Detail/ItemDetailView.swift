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
        Form {
            Section {
            } header: {
                VStack(alignment: .leading, spacing: 16) {
                    HeroHeader(
                        item: item,
                        folderName: store.folder(id: item.folderID)?.name,
                        vault: store.vaults.count > 1 ? store.vault(id: item.vaultID) : nil
                    )
                    if item.expiresAt != nil || item.allowsAgentAccess {
                        StatusCards(item: item)
                    }
                }
                .textCase(nil)
                .foregroundStyle(.primary)
                .font(nil)
                .padding(.bottom, 12)
            }
            fieldSections
            customFieldsSection
            notesSection
            Section {
            } footer: {
                MetadataFooter(item: item)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
        .toolbar { toolbarContent }
    }

    @ViewBuilder
    private var fieldSections: some View {
        let sections = item.kind.fieldSections
            .map { (title: $0.title, specs: $0.specs.filter { !item[$0.key].isEmpty }) }
            .filter { !$0.specs.isEmpty }
        ForEach(sections, id: \.title) { section in
            Section {
                ForEach(section.specs) { spec in
                    if spec.style == .oneTimeCode, let otp = item.oneTimePassword {
                        OneTimeCodeRow(label: spec.label, otp: otp)
                    } else {
                        FieldRow(label: spec.label, value: item[spec.key], style: spec.style)
                    }
                }
            } header: {
                if sections.count > 1, let title = section.title {
                    SectionTitle(title)
                }
            }
        }
    }

    @ViewBuilder
    private var customFieldsSection: some View {
        if !item.customFields.isEmpty {
            Section {
                ForEach(item.customFields) { field in
                    FieldRow(label: field.label, value: field.value, style: field.isSecret ? .password : .text)
                }
            } header: {
                SectionTitle("More Fields")
            }
        }
    }

    @ViewBuilder
    private var notesSection: some View {
        if !item.notes.isEmpty {
            Section {
                Text(item.notes)
                    .textSelection(.enabled)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } header: {
                if item.kind != .note {
                    SectionTitle("Notes")
                }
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
            Button {
                vm.sharing = item
            } label: {
                Label("Send Encrypted Copy", systemSymbol: .squareAndArrowUp)
            }
            .help("Send an encrypted copy through AirDrop, Messages, or Mail")
            Button(role: .destructive) {
                vm.requestDelete(item)
            } label: {
                Label("Delete", systemSymbol: .trash)
            }
            .help("Delete")
        }
    }
}

private struct SectionTitle: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.body.weight(.semibold))
            .foregroundStyle(.primary)
    }
}
