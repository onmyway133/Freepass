//
//  PasskeyRows.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct PasskeyRows: View {
    let item: VaultItem
    @Environment(VaultStore.self) private var store
    @State private var pendingDelete: Passkey?

    var body: some View {
        let passkeys = store.passkeys(for: item)
        if !passkeys.isEmpty {
            Section(passkeys.count == 1 ? "Passkey" : "Passkeys") {
                ForEach(passkeys) { passkey in
                    HStack(spacing: 12) {
                        InfoRow(
                            emoji: "locked_with_key", color: .blue,
                            title: passkey.userName.isEmpty ? passkey.relyingParty : passkey.userName,
                            detail: "For \(passkey.relyingParty), created \(passkey.createdAt.formatted(date: .abbreviated, time: .omitted))"
                        )
                        Spacer(minLength: 0)
                        Button("Delete Passkey", systemImage: "trash") { pendingDelete = passkey }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.glass)
                            .buttonBorderShape(.circle)
                    }
                }
            }
            .alert(
                "Delete the passkey for \(pendingDelete?.relyingParty ?? "")?",
                isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                presenting: pendingDelete
            ) { passkey in
                Button("Delete", role: .destructive) { Task { await store.delete(passkey) } }
            } message: { _ in
                Text("It can't be brought back. Make sure you can sign in another way.")
            }
        }
    }
}
