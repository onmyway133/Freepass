//
//  ItemEditorView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ItemEditorView: View {
    let isNew: Bool
    let onSave: (VaultItem) -> Void
    @State private var draft: VaultItem
    @State private var isSaving = false
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    init(item: VaultItem, isNew: Bool, onSave: @escaping (VaultItem) -> Void) {
        self.isNew = isNew
        self.onSave = onSave
        _draft = State(initialValue: item)
    }

    var body: some View {
        Form {
            basicsSection
            fieldsSection
            CustomFieldsSection(fields: $draft.customFields)
            notesSection
            OrganizeSection(draft: $draft)
            SecuritySection(draft: $draft)
        }
        .formStyle(.grouped)
        .frame(minWidth: 520, idealWidth: 560, minHeight: 560, idealHeight: 680)
        .navigationTitle(isNew ? "New \(draft.kind.title)" : "Edit \(draft.kind.title)")
        .toolbar { toolbarContent }
    }

    private var basicsSection: some View {
        Section {
            HStack(spacing: 12) {
                IconBadge(symbol: draft.kind.symbol, color: draft.kind.color, size: 36)
                TextField("Title", text: $draft.title, prompt: Text("Title"))
                    .textFieldStyle(.plain)
                    .font(.title3.weight(.semibold))
                    .labelsHidden()
            }
            if isNew {
                Picker("Kind", selection: $draft.kind) {
                    ForEach(VaultItem.Kind.allCases) { kind in
                        Label(kind.title, systemSymbol: kind.symbol).tag(kind)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var fieldsSection: some View {
        if !draft.kind.fieldSpecs.isEmpty {
            Section {
                ForEach(draft.kind.fieldSpecs) { spec in
                    FieldEditorRow(spec: spec, value: fieldBinding(spec.key))
                }
            }
        }
    }

    private var notesSection: some View {
        Section(draft.kind == .note ? "Note" : "Notes") {
            TextEditor(text: $draft.notes)
                .font(.body)
                .frame(minHeight: draft.kind == .note ? 200 : 70)
                .scrollContentBackground(.hidden)
        }
    }

    private var toolbarContent: some ToolbarContent {
        Group {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(!canSave || isSaving)
            }
        }
    }

    private var canSave: Bool {
        !draft.title.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func fieldBinding(_ key: VaultItem.Field.Key) -> Binding<String> {
        Binding(get: { draft[key] }, set: { draft[key] = $0 })
    }

    private func save() {
        isSaving = true
        var item = draft
        item.title = item.title.trimmingCharacters(in: .whitespaces)
        item.customFields.removeAll { $0.label.isEmpty && $0.value.isEmpty }
        let keys = Set(item.kind.fieldSpecs.map(\.key.rawValue))
        item.fields = item.fields.filter { keys.contains($0.key) }
        Task {
            if await store.save(item) {
                onSave(item)
                dismiss()
            }
            isSaving = false
        }
    }
}
