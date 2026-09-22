//
//  VaultEditorView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct VaultEditorView: View {
    struct Request: Identifiable {
        let id = UUID()
        let vault: Vault
        let isNew: Bool
    }

    let request: Request
    var onSave: (Vault) -> Void
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Vault
    @FocusState private var isNameFocused: Bool

    init(request: Request, onSave: @escaping (Vault) -> Void) {
        self.request = request
        self.onSave = onSave
        _draft = State(initialValue: request.vault)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            iconGrid
            colorRow
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(request.isNew ? "Create Vault" : "Save") { save() }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(trimmedName.isEmpty)
            }
        }
        .padding(22)
        .frame(width: 420)
        .onAppear { isNameFocused = true }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemSymbol: draft.icon.symbol)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(draft.tint.color.gradient, in: .rect(cornerRadius: 16, style: .continuous))
                .contentTransition(.symbolEffect(.replace))
            VStack(alignment: .leading, spacing: 4) {
                Text(request.isNew ? "New Vault" : "Edit Vault")
                    .font(.headline)
                TextField("Name, e.g. Work", text: $draft.name)
                    .textFieldStyle(.roundedBorder)
                    .focused($isNameFocused)
            }
        }
    }

    private var iconGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(36), spacing: 8), count: 8), spacing: 8) {
            ForEach(Vault.Icon.allCases) { icon in
                Button {
                    withAnimation(.snappy(duration: 0.2)) { draft.icon = icon }
                } label: {
                    Image(systemSymbol: icon.symbol)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(draft.icon == icon ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                        .frame(width: 36, height: 36)
                        .background(
                            draft.icon == icon ? AnyShapeStyle(draft.tint.color.gradient) : AnyShapeStyle(.quaternary.opacity(0.5)),
                            in: .rect(cornerRadius: 10, style: .continuous)
                        )
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(icon.rawValue)
                .accessibilityAddTraits(draft.icon == icon ? .isSelected : [])
            }
        }
    }

    private var colorRow: some View {
        HStack(spacing: 10) {
            ForEach(Vault.Tint.allCases) { tint in
                Button {
                    withAnimation(.snappy(duration: 0.2)) { draft.tint = tint }
                } label: {
                    Circle()
                        .fill(tint.color.gradient)
                        .frame(width: 22, height: 22)
                        .overlay {
                            if draft.tint == tint {
                                Circle().strokeBorder(.white, lineWidth: 2).padding(3)
                            }
                        }
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tint.rawValue)
                .accessibilityAddTraits(draft.tint == tint ? .isSelected : [])
            }
        }
    }

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespaces)
    }

    private func save() {
        var vault = draft
        vault.name = trimmedName
        Task {
            if await store.saveVault(vault) {
                onSave(vault)
                dismiss()
            }
        }
    }
}
