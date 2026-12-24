//
//  RestoreForm.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct RestoreForm: View {
    @Bindable var model: RestoreModel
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
        .fileImporter(isPresented: $choosesFile, allowedContentTypes: [.freepassBackup]) { result in
            if case .success(let url) = result { model.choose(url) }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.stage {
        case .choosing:
            hero("Restore from a backup", "Choose a file you made with Export All Data.")
            Section {
                InfoRow(emoji: "sparkles", color: .green, title: "Adds what's missing", detail: "Vaults, folders, tags and items that aren't in Freepass.")
                InfoRow(emoji: "shield", color: .blue, title: "Changes nothing else", detail: "Items you already have stay as they are.")
            }
        case .locked, .opening:
            hero("Restore from a backup", model.file?.name ?? "")
            Section {
                SecureField("Passphrase", text: $model.passphrase)
                    .onSubmit { model.open() }
                    .disabled(model.isBusy)
            } footer: {
                Text("The passphrase you used when you exported. You can check what's in the file before anything is added.")
            }
        case .review(let backup):
            let plan = model.plan(for: backup, in: store)
            hero("Ready to restore", "Exported \(backup.exportedAt.formatted(date: .long, time: .shortened))")
            Section("To Add") {
                LabeledContent("Items", value: plan.items.count, format: .number)
                LabeledContent("Vaults", value: plan.vaults.count, format: .number)
                LabeledContent("Folders", value: plan.folders.count, format: .number)
                LabeledContent("Saved tags", value: plan.tags.count, format: .number)
                LabeledContent("Passkeys", value: plan.passkeys.count, format: .number)
            }
            existing(plan)
        case .restoring(let done, let total):
            hero("Adding \(done) of \(total)", model.file?.name ?? "")
            ProgressView(value: Double(done), total: Double(max(total, 1)))
        case .finished(let plan):
            TransferHero(emoji: "party_popper", title: "Restored \(ImportText.items(plan.items.count))", detail: model.file?.name ?? "")
            existing(plan)
        }
    }

    private func hero(_ title: String, _ detail: String) -> some View {
        TransferHero(emoji: "counterclockwise_arrows_button", title: title, detail: detail)
    }

    @ViewBuilder
    private func existing(_ plan: RestorePlan) -> some View {
        if plan.identical + plan.kept > 0 {
            Section("Already in Freepass") {
                if plan.identical > 0 {
                    LabeledContent("Same as the backup", value: plan.identical, format: .number)
                }
                if plan.kept > 0 {
                    LabeledContent("Different, kept as they are", value: plan.kept, format: .number)
                }
            }
        }
    }

    @ViewBuilder
    private var action: some View {
        switch model.stage {
        case .choosing:
            BottomAction(title: "Choose File") { choosesFile = true }
        case .locked, .opening:
            BottomAction(title: "Open", isBusy: model.isBusy, isDisabled: model.passphrase.isEmpty) { model.open() }
        case .review(let backup):
            let plan = model.plan(for: backup, in: store)
            BottomAction(title: plan.isEmpty ? "Nothing to Restore" : "Restore", isDisabled: plan.isEmpty) { model.start(in: store) }
        case .restoring:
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
