//
//  ShareItemSheet.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ShareItemSheet: View {
    let item: VaultItem
    @Environment(\.dismiss) private var dismiss
    @Environment(ClipboardService.self) private var clipboard
    @State private var passphrase = ItemSharing.suggestedPassphrase()
    @State private var fileURL: URL?
    @State private var isSealing = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    HStack(spacing: 12) {
                        IconBadge(symbol: item.kind.symbol, color: item.kind.color, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title.isEmpty ? item.kind.title : item.title)
                                .font(.headline)
                            Text(ItemSharing.fileName(for: item))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section {
                    HStack {
                        TextField("Passphrase", text: $passphrase)
                            .font(.body.monospaced())
                            .labelsHidden()
                            .onChange(of: passphrase) { fileURL = nil }
                        Button("New Passphrase", systemSymbol: .arrowClockwise) {
                            passphrase = ItemSharing.suggestedPassphrase()
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                        .help("Suggest another passphrase")
                        Button("Copy Passphrase", systemSymbol: .docOnDoc) {
                            clipboard.copy(passphrase, label: "Passphrase", kind: .secret)
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                        .help("Copy Passphrase")
                    }
                } header: {
                    Text("Passphrase")
                } footer: {
                    Text("The file is encrypted with this passphrase. Tell it to the other person in "
                         + "person or by phone, not in the same message as the file. "
                         + (Edition.supportsAgents ? "Folders, favorites, and agent access aren't included." : "Folders and favorites aren't included."))
                }
                if let errorMessage {
                    Label(errorMessage, systemSymbol: .exclamationmarkTriangleFill)
                        .foregroundStyle(.red)
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            Divider()
            actionBar
        }
        .frame(width: 480, height: 380)
    }

    private var actionBar: some View {
        HStack {
            Spacer()
            Button("Done") { dismiss() }
                .buttonStyle(.glass)
                .keyboardShortcut(.cancelAction)
            if let fileURL {
                ShareLink(item: fileURL) {
                    Label("Share File", systemSymbol: .squareAndArrowUp)
                }
                .buttonStyle(.glassProminent)
            } else {
                Button {
                    seal()
                } label: {
                    if isSealing {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Encrypt", systemSymbol: .lock)
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(isSealing || passphrase.count < ItemSharing.minimumPassphraseLength)
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding(16)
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
