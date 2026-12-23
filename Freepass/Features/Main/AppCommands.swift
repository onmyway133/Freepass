//
//  AppCommands.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI
import UniformTypeIdentifiers

struct AppCommands: Commands {
    @FocusedValue(\.mainViewModel) private var vm

    var body: some Commands {
        #if STANDALONE
        CommandGroup(after: .appInfo) {
            Button("Check for Updates…") { UpdaterService.shared.checkForUpdates() }
        }
        #endif
        CommandGroup(replacing: .newItem) {
            Button("New Item") {
                vm?.startNew(kind: vm?.defaultNewKind ?? .login)
            }
            .keyboardShortcut("n", modifiers: .command)
            .disabled(vm == nil)
            Menu("New") {
                ForEach(VaultItem.Kind.allCases) { kind in
                    Button(kind.title) { vm?.startNew(kind: kind) }
                }
            }
            .disabled(vm == nil)
        }
        CommandMenu("Vault") {
            Button("All Vaults") { vm?.vaultID = nil }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(vm == nil)
            Divider()
            ForEach(Array(VaultStore.shared.vaults.prefix(9).enumerated()), id: \.element.id) { index, vault in
                Button(vault.name) { vm?.vaultID = vault.id }
                    .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
                    .disabled(vm == nil)
            }
        }
        CommandGroup(after: .newItem) {
            Button("Open Shared Item…") { openSharedItem() }
                .keyboardShortcut("o", modifiers: .command)
                .disabled(vm == nil)
            Button("Import from Another App…") { vm?.startImport() }
                .keyboardShortcut("i", modifiers: [.command, .shift])
                .disabled(vm == nil)
            Divider()
            Button("Export All Data…") { vm?.startExport() }
                .disabled(vm == nil || VaultStore.shared.isDemo)
            Button("Restore from Backup…") { vm?.startRestore() }
                .disabled(vm == nil || VaultStore.shared.isDemo)
            Divider()
            Button("Lock Vault") {
                LockService.shared.lock()
            }
            .keyboardShortcut("l", modifiers: [.command, .control])
        }
    }

    private func openSharedItem() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.freepassItem]
        panel.message = "Choose a .freepass file someone sent you"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        SharedItemInbox.shared.receive(url)
    }
}
