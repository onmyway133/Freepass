//
//  NewGroupSheet.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct NewGroupSheet: View {
    enum Kind {
        case folder
        case tag

        var title: String {
            switch self {
            case .folder: "New Folder"
            case .tag: "New Tag"
            }
        }

        var symbol: SFSymbol {
            switch self {
            case .folder: .folderFill
            case .tag: .tagFill
            }
        }

        var message: String {
            switch self {
            case .folder: "Group items inside a vault. An item lives in one folder."
            case .tag: "Label items across folders and vaults. An item can have many tags."
            }
        }
    }

    let kind: Kind
    @Bindable var vm: MainViewModel
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var vaultID: Vault.ID = Vault.defaultID

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    hero
                }
                Section {
                    TextField("Name", text: $name, prompt: Text(kind == .folder ? "Projects" : "work"))
                        .onSubmit(create)
                } footer: {
                    if let duplicate {
                        Label("“\(duplicate)” already exists.", systemSymbol: .exclamationmarkCircleFill)
                            .foregroundStyle(.orange)
                    }
                }
                choiceSection
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            Divider()
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
                Button("Create") { create() }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(trimmed.isEmpty || duplicate != nil)
            }
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .padding(16)
        }
        .frame(width: 440, height: 450)
        .onAppear {
            vaultID = vm.vaultID ?? Vault.defaultID
        }
    }

    private var hero: some View {
        VStack(spacing: 10) {
            IconBadge(symbol: kind.symbol, color: color, size: 64)
                .shadow(color: color.opacity(0.35), radius: 10, y: 4)
                .animation(.snappy, value: color)
            Text(trimmed.isEmpty ? kind.title : trimmed)
                .font(.title2.bold())
                .foregroundStyle(trimmed.isEmpty ? .secondary : .primary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
            Text(kind.message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private var choiceSection: some View {
        switch kind {
        case .folder:
            Section("Vault") {
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    ForEach(store.vaults) { vault in
                        SelectChip(
                            title: vault.name, symbol: vault.icon.symbol, color: vault.tint.color,
                            isSelected: vault.id == vaultID
                        ) {
                            vaultID = vault.id
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        case .tag:
            let tags = store.allTagNames
            if !tags.isEmpty {
                Section("Existing Tags") {
                    FlowLayout(spacing: 6, lineSpacing: 6) {
                        ForEach(tags, id: \.self) { tag in
                            Label(tag, systemSymbol: .tagFill)
                                .labelStyle(CompactLabelStyle())
                                .font(.callout.weight(.medium))
                                .foregroundStyle(Chip.color(forTag: tag))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Chip.color(forTag: tag).opacity(0.14), in: .capsule)
                                .fixedSize()
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private var trimmed: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var color: Color {
        switch kind {
        case .folder: store.vault(id: vaultID)?.tint.color ?? .blue
        case .tag: trimmed.isEmpty ? .pink : Chip.color(forTag: trimmed)
        }
    }

    private var duplicate: String? {
        guard !trimmed.isEmpty else { return nil }
        switch kind {
        case .folder:
            return store.folders(in: vaultID)
                .first { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }?.name
        case .tag:
            return store.allTagNames.first { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        }
    }

    private func create() {
        guard !trimmed.isEmpty, duplicate == nil else { return }
        let name = trimmed
        switch kind {
        case .folder:
            var folder = Folder(name: name)
            if vaultID != Vault.defaultID { folder.vaultID = vaultID }
            Task {
                if await store.saveFolder(folder) {
                    if vm.vaultID != nil { vm.vaultID = vaultID }
                    vm.sidebar = .folder(folder.id)
                }
            }
        case .tag:
            Task {
                if let tag = await store.createTag(name) { vm.sidebar = .tag(tag) }
            }
        }
        dismiss()
    }
}

private struct SelectChip: View {
    let title: String
    let symbol: SFSymbol
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemSymbol: isSelected ? .checkmarkCircleFill : symbol)
                    .contentTransition(.symbolEffect(.replace))
                Text(title)
            }
            .fixedSize()
        }
        .buttonStyle(isSelected ? AnyPrimitiveButtonStyle(.glassProminent) : AnyPrimitiveButtonStyle(.glass))
        .buttonBorderShape(.capsule)
        .tint(color)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct AnyPrimitiveButtonStyle: PrimitiveButtonStyle {
    private let make: (Configuration) -> AnyView

    init<S: PrimitiveButtonStyle>(_ style: S) {
        make = { AnyView(style.makeBody(configuration: $0)) }
    }

    func makeBody(configuration: Configuration) -> some View {
        make(configuration)
    }
}
