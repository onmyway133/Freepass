//
//  OpenSharedItemSheet.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct OpenSharedItemSheet: View {
    let file: SharedItemInbox.File
    let onOpen: (VaultItem) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var passphrase = ""
    @State private var isOpening = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    HStack(spacing: 12) {
                        IconBadge(symbol: .lockDocFill, color: .blue, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Open Shared Item")
                                .font(.headline)
                            Text(file.name)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section {
                    SecureField("Passphrase", text: $passphrase)
                        .onSubmit(open)
                } footer: {
                    Text(errorMessage ?? "Ask the sender for the passphrase. You can check the item before saving it.")
                        .foregroundStyle(errorMessage == nil ? Color.secondary : Color.red)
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
                Button {
                    open()
                } label: {
                    if isOpening {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("Open")
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(passphrase.isEmpty || isOpening)
            }
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .padding(16)
        }
        .frame(width: 440, height: 290)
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

@MainActor
@Observable
final class SharedItemInbox {
    static let shared = SharedItemInbox()

    struct File: Identifiable {
        let id = UUID()
        let name: String
        let data: Data
    }

    var pending: File?
    var pendingBackup: File?

    func receive(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else {
            VaultStore.shared.errorMessage = "Couldn't read “\(url.lastPathComponent)”."
            return
        }
        let file = File(name: url.lastPathComponent, data: data)
        if url.pathExtension.lowercased() == VaultBackup.fileExtension {
            pendingBackup = file
        } else {
            pending = file
        }
    }

    nonisolated static func cleanUpTemporaryFiles() {
        let temp = FileManager.default.temporaryDirectory
        let contents = (try? FileManager.default.contentsOfDirectory(at: temp, includingPropertiesForKeys: nil)) ?? []
        for url in contents where url.lastPathComponent.hasPrefix("Share-") {
            try? FileManager.default.removeItem(at: url)
        }
    }
}
