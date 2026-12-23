//
//  GroupEditorView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct GroupEditorView: View {
    enum Request: Identifiable, Hashable {
        case newFolder
        case newTag
        case folder(Folder)
        case tag(String)

        var id: Self { self }

        var isFolder: Bool {
            switch self {
            case .newFolder, .folder: true
            case .newTag, .tag: false
            }
        }

        var isNew: Bool { self == .newFolder || self == .newTag }

        var title: String {
            switch self {
            case .newFolder: "New Folder"
            case .newTag: "New Tag"
            case .folder: "Folder"
            case .tag: "Tag"
            }
        }

        var message: String {
            switch self {
            case .newFolder, .folder: "Group items inside a vault. An item lives in one folder."
            case .newTag: "Label items across folders and vaults. An item can have many tags."
            case .tag: "Changes apply to every item with this tag."
            }
        }
    }

    let request: Request
    @Bindable var vm: MainViewModel
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var tint: Vault.Tint?
    @State private var isSaving = false
    @FocusState private var isNameFocused: Bool
    @State private var vaultID: Vault.ID = Vault.defaultID

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    hero
                }
                Section {
                    TextField("Name", text: $name, prompt: Text(request.isFolder ? "Projects" : "work"))
                        .focused($isNameFocused)
                        .onSubmit(save)
                    LabeledContent("Color") {
                        TintPicker(tint: $tint, automatic: request.isFolder ? nil : automaticColor, fallback: .blue)
                    }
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
                Button(request.isNew ? "Create" : "Save") { save() }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(trimmed.isEmpty || duplicate != nil || isSaving)
            }
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .padding(16)
        }
        .frame(width: 440, height: request.isNew ? 490 : 380)
        .onAppear {
            vaultID = vm.vaultID ?? Vault.defaultID
            switch request {
            case .newFolder, .newTag:
                break
            case .folder(let folder):
                name = folder.name
                tint = folder.tint
                vaultID = folder.resolvedVaultID
            case .tag(let tag):
                name = tag
                tint = store.tint(forTag: tag)
            }
            isNameFocused = true
        }
    }

    private var hero: some View {
        VStack(spacing: 10) {
            preview
                .shadow(color: color.opacity(0.35), radius: 10, y: 4)
                .animation(.snappy, value: color)
            Text(trimmed.isEmpty ? request.title : trimmed)
                .font(.title2.bold())
                .foregroundStyle(trimmed.isEmpty ? .secondary : .primary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
            Text(request.message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private var preview: some View {
        if request.isFolder {
            IconBadge(symbol: .folderFill, color: color, size: 64)
        } else {
            Circle()
                .fill(color)
                .frame(width: 44, height: 44)
                .frame(height: 64)
        }
    }

    @ViewBuilder
    private var choiceSection: some View {
        switch request {
        case .folder, .tag:
            EmptyView()
        case .newFolder:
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
        case .newTag:
            let tags = store.allTagNames
            if !tags.isEmpty {
                Section("Existing Tags") {
                    FlowLayout(spacing: 6, lineSpacing: 6) {
                        ForEach(tags, id: \.self) { tag in
                            Label(tag, systemSymbol: .circleFill)
                                .labelStyle(CompactLabelStyle())
                                .font(.callout.weight(.medium))
                                .foregroundStyle(store.color(forTag: tag))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(store.color(forTag: tag).opacity(0.14), in: .capsule)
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
        if let tint { return tint.color }
        return request.isFolder ? .blue : automaticColor
    }

    private var automaticColor: Color {
        trimmed.isEmpty ? .pink : Chip.automaticColor(forTag: trimmed)
    }

    private var duplicate: String? {
        guard !trimmed.isEmpty else { return nil }
        switch request {
        case .newFolder:
            return otherFolder(than: nil)
        case .folder(let folder):
            return folder.name.caseInsensitiveCompare(trimmed) == .orderedSame ? nil : otherFolder(than: folder)
        case .newTag:
            return store.otherTag(named: trimmed, than: nil)
        case .tag(let tag):
            return store.otherTag(named: trimmed, than: tag)
        }
    }

    private func otherFolder(than folder: Folder?) -> String? {
        store.folders(in: vaultID)
            .first { $0.id != folder?.id && $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }?.name
    }

    private func save() {
        guard !trimmed.isEmpty, duplicate == nil, !isSaving else { return }
        isSaving = true
        Task {
            await apply(name: trimmed)
            dismiss()
        }
    }

    private func apply(name: String) async {
        switch request {
        case .newFolder:
            var folder = Folder(name: name, tint: tint)
            if vaultID != Vault.defaultID { folder.vaultID = vaultID }
            if await store.saveFolder(folder) {
                if vm.vaultID != nil { vm.vaultID = vaultID }
                vm.sidebar = .folder(folder.id)
            }
        case .folder(var folder):
            folder.name = name
            folder.tint = tint
            await store.saveFolder(folder)
        case .newTag:
            if let tag = await store.createTag(name, tint: tint) { vm.sidebar = .tag(tag) }
        case .tag(let tag):
            let isSelected = vm.sidebar == .tag(tag)
            if await store.updateTag(tag, to: name, tint: tint), isSelected { vm.sidebar = .tag(name) }
        }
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
