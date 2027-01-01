//
//  ImportForm.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ImportForm: View {
    @Bindable var model: ImportModel
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var choosesFile = false

    var body: some View {
        TransferSheet(isBusy: model.isBusy, isFinished: isFinished) {
            content
            ErrorSection(message: model.errorMessage)
        } action: {
            action
        }
        .fileImporter(isPresented: $choosesFile, allowedContentTypes: ImportModel.fileTypes) { result in
            if case .success(let url) = result { model.open(url) }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.stage {
        case .choosing:
            TransferHero(emoji: "inbox_tray", title: "Bring everything over", detail: "Export a file from your old app, then choose it here. It never leaves your device.")
            Section {
                InfoRow(emoji: "locked", color: .blue, title: "1Password", detail: "Export in the 1PUX format on a computer.")
                InfoRow(emoji: "key", color: .gray, title: "Apple Passwords", detail: "Export all passwords to a CSV file.")
                InfoRow(emoji: "shield", color: .indigo, title: "Bitwarden", detail: "Export as .json or .zip, without encryption.")
                InfoRow(emoji: "locked_with_key", color: .teal, title: "Uplock", detail: "Export your data in the ZIP format.")
                InfoRow(emoji: "scroll", color: .green, title: "Other apps and browsers", detail: "A .csv file with a password column.")
            } footer: {
                Text("Passkeys and attached files can't be imported. Keep the other app until you've moved those.")
            }
        case .reading:
            TransferHero(emoji: "eyes", title: "Reading", detail: model.fileName)
        case .review(let batch):
            review(batch)
        case .importing(let done, let total):
            TransferHero(emoji: "inbox_tray", title: "Adding \(done) of \(total)", detail: model.fileName)
            ProgressView(value: Double(done), total: Double(max(total, 1)))
        case .finished(let plan, let batch):
            TransferHero(
                emoji: "party_popper", title: "Imported \(ImportText.items(plan.items.count))",
                detail: "Added to \(store.vault(id: model.vaultID)?.name ?? "your vault")."
            )
            Section {
                InfoRow(emoji: "warning", color: .red, title: "Delete the exported file", detail: "Anyone who opens it can read your passwords.")
            }
            skipped(batch)
        }
    }

    @ViewBuilder
    private func review(_ batch: ImportBatch) -> some View {
        let plan = model.plan(for: batch, in: store)
        let groups = Dictionary(grouping: plan.items, by: \.kind)
        TransferHero(emoji: "eyes", title: "Import from \(batch.source)", detail: model.fileName)
        Section {
            LabeledContent("Import into") {
                OptionButton(
                    label: "Vault",
                    options: store.vaults.map { .init(value: $0.id, title: $0.name, emoji: $0.icon.emoji) },
                    selection: $model.vaultID
                )
            }
            if !plan.folders.isEmpty {
                LabeledContent("New folders", value: plan.folders.count, format: .number)
            }
            if plan.duplicates > 0 {
                LabeledContent("Already there, skipped", value: plan.duplicates, format: .number)
            }
        }
        if !groups.isEmpty {
            Section("New Items") {
                ForEach(VaultItem.Kind.allCases.filter { groups[$0] != nil }) { kind in
                    LabeledContent {
                        Text(groups[kind]?.count ?? 0, format: .number)
                    } label: {
                        InfoRow(emoji: kind.emoji, color: kind.color, title: kind.pluralTitle)
                    }
                }
            }
        }
        skipped(batch)
    }

    @ViewBuilder
    private func skipped(_ batch: ImportBatch) -> some View {
        if batch.skippedPasskeys + batch.skippedAttachments > 0 {
            Section("Can't Be Imported") {
                if batch.skippedPasskeys > 0 {
                    LabeledContent("Passkeys", value: batch.skippedPasskeys, format: .number)
                }
                if batch.skippedAttachments > 0 {
                    LabeledContent("Attached files", value: batch.skippedAttachments, format: .number)
                }
            }
        }
    }

    @ViewBuilder
    private var action: some View {
        switch model.stage {
        case .choosing, .reading:
            BottomAction(title: "Choose File", isBusy: model.isBusy) { choosesFile = true }
        case .review(let batch):
            let count = model.plan(for: batch, in: store).items.count
            BottomAction(title: count == 0 ? "Nothing to Import" : "Import \(ImportText.items(count))", isDisabled: count == 0) {
                model.start(in: store)
            }
        case .importing:
            EmptyView()
        case .finished:
            BottomAction(title: "Done") { dismiss() }
        }
    }

    private var isFinished: Bool {
        if case .finished = model.stage { return true }
        return false
    }
}
