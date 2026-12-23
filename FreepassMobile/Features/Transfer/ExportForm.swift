//
//  ExportForm.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ExportForm: View {
    @Bindable var model: ExportModel
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        TransferSheet(isBusy: model.isBusy, isFinished: isFinished) {
            if case .finished(let url, let count) = model.stage {
                TransferHero(emoji: "party_popper", title: "\(ImportText.items(count)) ready", detail: url.lastPathComponent)
                Section {
                    PassphraseReminder(passphrase: model.passphrase)
                    InfoRow(emoji: "file_folder", color: .blue, title: "Save the file somewhere safe", detail: "Files, AirDrop or another device. Freepass doesn't keep a copy.")
                }
            } else {
                TransferHero(emoji: "outbox_tray", title: "Export all data", detail: "Saves everything in Freepass to one encrypted file.")
                Section {
                    LabeledContent("Items", value: store.items.count, format: .number)
                    LabeledContent("Vaults", value: store.vaults.count, format: .number)
                    LabeledContent("Folders", value: store.folders.count, format: .number)
                    LabeledContent("Tags", value: store.allTagNames.count, format: .number)
                    if store.unreadableCount > 0 {
                        InfoRow(emoji: "warning", color: .orange, title: "\(store.unreadableCount) unreadable", detail: "These can't be read and won't be exported.")
                    }
                }
                Section {
                    PassphraseRow(passphrase: $model.passphrase)
                        .disabled(model.isBusy)
                } header: {
                    Text("Passphrase")
                } footer: {
                    Text("You need this to open the file, and Freepass can't recover it. Keep it somewhere other than Freepass.")
                }
            }
            ErrorSection(message: model.errorMessage)
        } action: {
            if case .finished(let url, _) = model.stage {
                HStack(spacing: 10) {
                    Button { dismiss() } label: { label("Done") }
                        .buttonStyle(.glass)
                    ShareLink(item: url) { label("Save or Share") }
                        .buttonStyle(.glassProminent)
                }
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            } else {
                BottomAction(title: "Export", isBusy: model.isBusy, isDisabled: !model.canExport) {
                    model.start(from: store, chooseDestination: Self.temporaryFile)
                }
            }
        }
    }

    private var isFinished: Bool {
        if case .finished = model.stage { return true }
        return false
    }

    private func label(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
    }

    private static func temporaryFile() async -> URL? {
        let folder = FileManager.default.temporaryDirectory.appending(path: "Share-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appending(path: VaultBackup.fileName())
    }
}

private struct PassphraseReminder: View {
    let passphrase: String
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        HStack {
            InfoRow(emoji: "key", color: .orange, title: "Keep the passphrase safe", detail: "Without it, nobody can open this file.")
            Spacer(minLength: 8)
            Button("Copy") { clipboard.copy(passphrase, label: "Passphrase", kind: .secret) }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
        }
    }
}
