//
//  ShareItemForm.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ShareItemForm: View {
    let item: VaultItem
    @State private var passphrase = ItemSharing.suggestedPassphrase()
    @State private var fileURL: URL?
    @State private var isSealing = false
    @State private var errorMessage: String?

    var body: some View {
        TransferSheet {
            TransferHero(
                emoji: "locked_with_pen", title: "Send “\(item.title)”",
                detail: "It goes out as an encrypted file that only opens with this passphrase."
            )
            Section {
                PassphraseRow(passphrase: $passphrase)
                    .onChange(of: passphrase) { fileURL = nil }
            } header: {
                Text("Passphrase")
            } footer: {
                Text("Tell the other person in person or by phone, not in the same message as the file.")
            }
            ErrorSection(message: errorMessage)
        } action: {
            if let fileURL {
                ShareLink(item: fileURL) {
                    Text("Share File")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            } else {
                BottomAction(
                    title: "Encrypt", isBusy: isSealing,
                    isDisabled: passphrase.count < ItemSharing.minimumPassphraseLength, action: seal
                )
            }
        }
    }

    private func seal() {
        isSealing = true
        errorMessage = nil
        let item = item
        let passphrase = passphrase
        Task {
            do {
                let url = try await Task.detached {
                    try ItemSharing.writeTemporaryFile(item, passphrase: passphrase)
                }.value
                if passphrase == self.passphrase { fileURL = url }
            } catch {
                errorMessage = error.localizedDescription
            }
            isSealing = false
        }
    }
}
