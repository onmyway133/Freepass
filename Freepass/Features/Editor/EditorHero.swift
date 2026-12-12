//
//  EditorHero.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

extension ItemEditorView {
    struct EditorHero: View {
        @Binding var draft: VaultItem
        let titlePrompt: String
        @Environment(VaultStore.self) private var store

        var body: some View {
            VStack(spacing: 12) {
                ItemIcon(item: draft, size: 64)
                VStack(spacing: 3) {
                    TextField("Title", text: $draft.title, prompt: Text(titlePrompt))
                        .labelsHidden()
                        .textFieldStyle(.plain)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                    Text(draft.kind.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                FlowLayout(spacing: 6, lineSpacing: 6, centersRows: true) {
                    if store.vaults.count > 1 {
                        vaultMenu
                    }
                    folderMenu
                    ForEach(draft.tags, id: \.self) { tag in
                        tagChip(tag)
                    }
                    TagField(tags: $draft.tags, suggestions: store.allTagNames)
                    favoriteChip
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }

        private var vaultMenu: some View {
            let vault = store.vault(id: draft.resolvedVaultID)
            return Menu {
                Picker("Vault", selection: vaultBinding) {
                    ForEach(store.vaults) { vault in
                        Label(vault.name, systemSymbol: vault.icon.symbol).tag(vault.id)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } label: {
                chipLabel(vault?.name ?? "Vault", symbol: vault?.icon.symbol ?? .lockShieldFill, color: vault?.tint.color ?? .accentColor, showsChevron: true)
            }
            .chipMenu()
            .help("Vault")
        }

        private var folderMenu: some View {
            let folder = store.folder(id: draft.folderID)
            return Menu {
                Picker("Folder", selection: $draft.folderID) {
                    Text("No Folder").tag(Folder.ID?.none)
                    ForEach(store.folders(in: draft.resolvedVaultID)) { folder in
                        Text(folder.name).tag(Folder.ID?.some(folder.id))
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } label: {
                chipLabel(folder?.name ?? "No Folder", symbol: .folderFill, color: folder == nil ? .secondary : .blue, showsChevron: true)
            }
            .chipMenu()
            .help("Folder")
        }

        private func tagChip(_ tag: String) -> some View {
            Button {
                draft.tags.removeAll { $0 == tag }
            } label: {
                chipLabel(tag, symbol: .tagFill, color: Chip.color(forTag: tag), trailing: .xmark)
            }
            .buttonStyle(.plain)
            .help("Remove tag \(tag)")
            .accessibilityLabel("Remove tag \(tag)")
        }

        private var favoriteChip: some View {
            Button {
                draft.isFavorite.toggle()
            } label: {
                chipLabel("Favorite", symbol: draft.isFavorite ? .starFill : .star, color: draft.isFavorite ? .yellow : .secondary)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(draft.isFavorite ? .isSelected : [])
        }

        private func chipLabel(
            _ text: String, symbol: SFSymbol, color: Color,
            trailing: SFSymbol? = nil, showsChevron: Bool = false
        ) -> some View {
            HStack(spacing: 4) {
                Image(systemSymbol: symbol)
                Text(text)
                if let trailing {
                    Image(systemSymbol: trailing).font(.caption2.bold())
                }
                if showsChevron {
                    Image(systemSymbol: .chevronUpChevronDown).font(.caption2.bold())
                }
            }
            .font(.callout.weight(.medium))
            .lineLimit(1)
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.14), in: .capsule)
            .contentShape(.capsule)
            .fixedSize()
        }

        private var vaultBinding: Binding<Vault.ID> {
            Binding {
                draft.resolvedVaultID
            } set: { id in
                draft.vaultID = id == Vault.defaultID ? nil : id
                if let folder = store.folder(id: draft.folderID), folder.resolvedVaultID != id {
                    draft.folderID = nil
                }
            }
        }
    }

    struct TagField: View {
        @Binding var tags: [String]
        let suggestions: [String]
        @State private var input = ""

        var body: some View {
            HStack(spacing: 4) {
                Image(systemSymbol: .plus)
                    .foregroundStyle(.secondary)
                TextField("Add tag", text: $input, prompt: Text("Add tag"))
                    .labelsHidden()
                    .textFieldStyle(.plain)
                    .frame(width: 70)
                    .onSubmit(commit)
                    .onChange(of: input) { _, newValue in
                        if newValue.contains(",") { commit() }
                    }
                    .textInputSuggestions {
                        ForEach(filteredSuggestions, id: \.self) { tag in
                            Text(tag).textInputCompletion(tag)
                        }
                    }
            }
            .font(.callout.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.secondary.opacity(0.14), in: .capsule)
            .fixedSize()
        }

        private var filteredSuggestions: [String] {
            let query = input.trimmingCharacters(in: .whitespaces)
            return suggestions
                .filter { tag in !tags.contains { $0.caseInsensitiveCompare(tag) == .orderedSame } }
                .filter { query.isEmpty || $0.localizedStandardContains(query) }
                .prefix(8)
                .map { $0 }
        }

        private func commit() {
            let new = input.split(separator: ",").map { String($0) }
            tags = VaultStore.normalizedTags(tags + new)
            input = ""
        }
    }
}

private extension View {
    func chipMenu() -> some View {
        menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
    }
}
