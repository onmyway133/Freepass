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
        VStack(spacing: 0) {
            Form {
                Section {
                    hero
                }
                Section {
                    TextField("Name", text: $draft.name, prompt: Text("Work"))
                        .focused($isNameFocused)
                        .onSubmit(save)
                }
                Section("Icon") {
                    iconGrid
                }
                Section("Color") {
                    colorRow
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            Divider()
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
                Button(request.isNew ? "Create" : "Save") { save() }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(trimmedName.isEmpty)
            }
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .padding(16)
        }
        .frame(width: 440, height: 640)
        .onAppear { isNameFocused = true }
    }

    private var hero: some View {
        VStack(spacing: 10) {
            IconBadge(symbol: draft.icon.symbol, color: draft.tint.color, size: 64)
                .contentTransition(.symbolEffect(.replace))
                .shadow(color: draft.tint.color.opacity(0.35), radius: 10, y: 4)
            Text(trimmedName.isEmpty ? "New Vault" : trimmedName)
                .font(.title2.bold())
                .foregroundStyle(trimmedName.isEmpty ? .secondary : .primary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
            Text("Keep items apart, like work and family. All vaults open with the same unlock.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }

    private var iconGrid: some View {
        GlassEffectContainer {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                ForEach(Vault.Icon.allCases) { icon in
                    let isSelected = draft.icon == icon
                    Button {
                        withAnimation(.snappy(duration: 0.2)) { draft.icon = icon }
                    } label: {
                        Image(systemSymbol: icon.symbol)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background(isSelected ? draft.tint.color : .clear, in: Self.tile)
                            .glassEffect(.regular.interactive(), in: Self.tile)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(icon.rawValue)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var colorRow: some View {
        HStack(spacing: 0) {
            ForEach(Vault.Tint.allCases) { tint in
                let isSelected = draft.tint == tint
                Button {
                    withAnimation(.snappy(duration: 0.2)) { draft.tint = tint }
                } label: {
                    Circle()
                        .fill(tint.color.gradient)
                        .frame(width: 26, height: 26)
                        .overlay {
                            Image(systemSymbol: .checkmark)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .opacity(isSelected ? 1 : 0)
                                .scaleEffect(isSelected ? 1 : 0.5)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(isSelected ? tint.color.opacity(0.2) : .clear, in: Self.tile)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tint.rawValue)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }

    private static let tile = RoundedRectangle(cornerRadius: 10, style: .continuous)

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespaces)
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }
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
