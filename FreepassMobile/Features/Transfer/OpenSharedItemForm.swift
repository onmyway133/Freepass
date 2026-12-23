//
//  OpenSharedItemForm.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct OpenSharedItemForm: View {
    let file: SharedItemInbox.File
    let onOpen: (VaultItem) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var passphrase = ""
    @State private var isOpening = false
    @State private var errorMessage: String?

    var body: some View {
        TransferSheet(isBusy: isOpening) {
            TransferHero(emoji: "wrapped_gift", title: "Someone sent you an item", detail: file.name)
            Section {
                SecureField("Passphrase", text: $passphrase)
                    .onSubmit(open)
            } footer: {
                Text("Ask the sender for the passphrase. You can check the item before saving it.")
            }
            ErrorSection(message: errorMessage)
        } action: {
            BottomAction(title: "Open", isBusy: isOpening, isDisabled: passphrase.isEmpty, action: open)
        }
    }

    private func open() {
        guard !passphrase.isEmpty, !isOpening else { return }
        isOpening = true
        errorMessage = nil
        let data = file.data
        let passphrase = passphrase
        Task {
            do {
                let item = try await Task.detached { try ItemSharing.open(data, passphrase: passphrase) }.value
                dismiss()
                onOpen(item)
            } catch {
                errorMessage = error.localizedDescription
            }
            isOpening = false
        }
    }
}
