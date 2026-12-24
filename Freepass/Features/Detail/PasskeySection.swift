//
//  PasskeySection.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct PasskeySection: View {
    let item: VaultItem
    @Environment(VaultStore.self) private var store
    @State private var pendingDelete: Passkey?

    var body: some View {
        let passkeys = store.passkeys(for: item)
        if !passkeys.isEmpty {
            Section {
                ForEach(passkeys) { passkey in
                    HStack(spacing: 10) {
                        IconBadge(symbol: .personBadgeKeyFill, color: .blue, size: 26)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(passkey.userName.isEmpty ? passkey.relyingParty : passkey.userName)
                                .fontWeight(.medium)
                            Text("For \(passkey.relyingParty), created \(passkey.createdAt.formatted(date: .abbreviated, time: .omitted))")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Button("Delete Passkey", systemSymbol: .trash) { pendingDelete = passkey }
                            .labelStyle(.iconOnly)
                            .formIconButton()
                            .help("Delete Passkey")
                    }
                }
            } header: {
                SectionTitle(passkeys.count == 1 ? "Passkey" : "Passkeys")
            }
            .confirmationDialog(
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
