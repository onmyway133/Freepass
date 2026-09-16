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
    @State private var confirmsDelete = false

    var body: some View {
        Form {
            HeaderSection(item: item, folderName: store.folder(id: item.folderID)?.name)
            fieldsSection
            customFieldsSection
            notesSection
            DetailsSection(item: item)
        }
        .formStyle(.grouped)
        .toolbar { toolbarContent }
        .confirmationDialog("Delete \(item.title)?", isPresented: $confirmsDelete) {
            Button("Delete", role: .destructive) {
                vm.selectedItemID = nil
                Task { await store.delete(item) }
            }
        } message: {
            Text("This removes it from iCloud Keychain on all your devices.")
        }
    }

    @ViewBuilder
    private var fieldsSection: some View {
        let specs = item.kind.fieldSpecs.filter { !item[$0.key].isEmpty }
        if !specs.isEmpty {
            Section {
                ForEach(specs) { spec in
                    FieldRow(label: spec.label, value: item[spec.key], style: spec.style)
                }
            }
        }
    }

    @ViewBuilder
    private var customFieldsSection: some View {
        if !item.customFields.isEmpty {
            Section("More Fields") {
                ForEach(item.customFields) { field in
                    FieldRow(label: field.label, value: field.value, style: field.isSecret ? .password : .text)
                }
            }
        }
    }

    @ViewBuilder
    private var notesSection: some View {
        if !item.notes.isEmpty {
            Section("Notes") {
                Text(item.notes)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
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
            .help("Edit")
            Button(role: .destructive) {
                confirmsDelete = true
            } label: {
                Label("Delete", systemSymbol: .trash)
            }
            .help("Delete")
        }
    }
}
