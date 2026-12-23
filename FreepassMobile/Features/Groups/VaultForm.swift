//
//  VaultForm.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct VaultForm: View {
    let isNew: Bool
    let onSave: (Vault) -> Void
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Vault

    init(vault: Vault, isNew: Bool, onSave: @escaping (Vault) -> Void) {
        self.isNew = isNew
        self.onSave = onSave
        _draft = State(initialValue: vault)
    }

    var body: some View {
        FormSheet(title: isNew ? "New Vault" : "Edit Vault", canConfirm: !trimmed.isEmpty, onConfirm: save) {
            Section {
                VStack(spacing: 12) {
                    EmojiTile(emoji: draft.icon.emoji, color: draft.tint.color, size: 96)
                    Text("Keep items apart, like work and family. All vaults open with the same unlock.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }
            Section {
                TextField("Name", text: $draft.name)
                    .textInputAutocapitalization(.words)
                LabeledContent("Color") {
                    OptionButton(
                        label: "Color",
                        options: Vault.Tint.allCases.map { .init(value: $0, title: $0.title, color: $0.color) },
                        selection: $draft.tint
                    )
                }
            }
            Section("Icon") { icons }
        }
    }

    private var icons: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 8)], spacing: 8) {
            ForEach(Vault.Icon.allCases) { icon in
                let isSelected = draft.icon == icon
                Button {
                    withAnimation(.snappy) { draft.icon = icon }
                } label: {
                    FluentEmoji(icon.emoji, size: 30)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(isSelected ? draft.tint.color.opacity(0.3) : .clear, in: .rect(cornerRadius: 14, style: .continuous))
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(icon.rawValue)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }

    private var trimmed: String { draft.name.trimmingCharacters(in: .whitespaces) }

    private func save() {
        var vault = draft
        vault.name = trimmed
        Task {
            if await store.saveVault(vault) {
                onSave(vault)
                dismiss()
            }
        }
    }
}
