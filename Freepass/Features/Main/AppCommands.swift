//
//  AppCommands.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct AppCommands: Commands {
    @FocusedValue(\.mainViewModel) private var vm

    var body: some Commands {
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
            Divider()
            Button("Lock Vault") {
                LockService.shared.lock()
            }
            .keyboardShortcut("l", modifiers: [.command, .control])
        }
    }
}
