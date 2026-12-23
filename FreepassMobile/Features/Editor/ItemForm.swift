//
//  ItemForm.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ItemForm: View {
    let isNew: Bool
    let onSave: (VaultItem) -> Void
    @State private var draft: VaultItem
    @State private var isSaving = false
    @State private var confirmsDiscard = false
    private let original: VaultItem
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    init(item: VaultItem, isNew: Bool, onSave: @escaping (VaultItem) -> Void) {
        self.isNew = isNew
        self.onSave = onSave
        original = item
        _draft = State(initialValue: item)
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 12) {
                    ItemTile(item: draft, size: 76)
                    TextField("Name", text: $draft.title)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                        .submitLabel(.done)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            fields
            Section(draft.kind == .note ? "Note" : "Secure Note") {
                TextField("Anything else to remember", text: $draft.notes, axis: .vertical)
                    .lineLimit(draft.kind == .note ? 8...30 : 2...12)
            }
            CustomFieldsEditor(fields: $draft.customFields)
            PlaceSection(draft: $draft)
            ExpirySection(expiresAt: $draft.expiresAt)
        }
        .navigationTitle(isNew ? "New \(draft.kind.title)" : "Edit \(draft.kind.title)")
        .navigationBarTitleDisplayMode(.inline)
        .interactiveDismissDisabled(draft != original)
        .toolbar {
            if !isNew {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) {
                        if draft == original { dismiss() } else { confirmsDiscard = true }
                    }
                    .confirmationDialog("Discard your changes?", isPresented: $confirmsDiscard, titleVisibility: .visible) {
                        Button("Discard Changes", role: .destructive) { dismiss() }
                    }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) { save() }
                    .disabled(!canSave || isSaving)
                    .accessibilityLabel("Save")
            }
        }
    }

    private var fields: some View {
        ForEach(draft.kind.fieldSections, id: \.title) { section in
            Section(section.title ?? "") {
                ForEach(section.specs) { spec in
                    FieldEditor(spec: spec, value: Binding(get: { draft[spec.key] }, set: { draft[spec.key] = $0 }))
                }
            }
        }
    }

    private var canSave: Bool {
        !draft.title.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func save() {
        isSaving = true
        var item = draft
        item.title = item.title.trimmingCharacters(in: .whitespaces)
        item.customFields.removeAll { $0.label.isEmpty && $0.value.isEmpty }
        item.fillExpiryFromFields()
        Task {
            if await store.save(item) {
                dismiss()
                onSave(item)
            }
            isSaving = false
        }
    }
}
