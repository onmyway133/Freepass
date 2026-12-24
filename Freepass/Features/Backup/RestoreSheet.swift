//
//  RestoreSheet.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct RestoreSheet: View {
    @Bindable var model: RestoreModel
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Form {
                content
                if let message = model.errorMessage {
                    Section {
                        Label(message, systemSymbol: .exclamationmarkTriangleFill)
                            .foregroundStyle(.red)
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            Divider()
            footer
        }
        .frame(width: 500, height: 540)
        .interactiveDismissDisabled(model.isBusy)
    }

    @ViewBuilder
    private var content: some View {
        switch model.stage {
        case .choosing:
            hero("Restore from Backup", "Choose a file you made with Export All Data.")
            Section {
                note(.plusCircleFill, .green, "Adds what's missing", "Vaults, folders, tags, and items that aren't in Freepass.")
                note(.shieldFill, .blue, "Changes nothing else", "Items you already have stay as they are.")
            }
        case .locked, .opening:
            hero("Restore from Backup", model.file?.name ?? "")
            Section {
                SecureField("Passphrase", text: $model.passphrase)
                    .onSubmit { model.open() }
                    .disabled(model.isBusy)
            } footer: {
                Text("The passphrase you used when you exported. You can check what's in the file before anything is added.")
            }
        case .review(let backup):
            let plan = model.plan(for: backup, in: store)
            hero("Restore from Backup", "Exported \(backup.exportedAt.formatted(date: .long, time: .shortened))")
            Section("To Add") {
                LabeledContent("Items", value: plan.items.count, format: .number)
                LabeledContent("Vaults", value: plan.vaults.count, format: .number)
                LabeledContent("Folders", value: plan.folders.count, format: .number)
                LabeledContent("Saved tags", value: plan.tags.count, format: .number)
                LabeledContent("Passkeys", value: plan.passkeys.count, format: .number)
            }
            existingSection(plan)
        case .restoring(let done, let total):
            hero("Restoring", model.file?.name ?? "")
            Section {
                ProgressView(value: Double(done), total: Double(max(total, 1))) {
                    Text("Adding \(done) of \(total)…")
                        .monospacedDigit()
                }
                .padding(.vertical, 6)
            }
        case .finished(let plan):
            SheetHero(symbol: .checkmark, color: .green, title: "Restored \(ImportText.items(plan.items.count))", detail: model.file?.name ?? "")
            existingSection(plan)
        }
    }

    private func hero(_ title: String, _ detail: String) -> some View {
        SheetHero(symbol: .clockArrowTriangleheadCounterclockwiseRotate90, title: title, detail: detail)
    }

    private func note(_ symbol: SFSymbol, _ color: Color, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 10) {
            IconBadge(symbol: symbol, color: color, size: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).fontWeight(.medium)
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func existingSection(_ plan: RestorePlan) -> some View {
        if plan.identical + plan.kept > 0 {
            Section {
                if plan.identical > 0 {
                    LabeledContent("Same as the backup", value: plan.identical, format: .number)
                }
                if plan.kept > 0 {
                    LabeledContent("Different, kept as they are", value: plan.kept, format: .number)
                }
            } header: {
                Text("Already in Freepass")
            }
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            switch model.stage {
            case .choosing:
                cancelButton
                Button("Choose File…") { model.chooseFile() }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
            case .locked, .opening:
                cancelButton
                Button {
                    model.open()
                } label: {
                    if model.isBusy {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("Open")
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(model.isBusy || model.passphrase.isEmpty)
            case .review(let backup):
                let plan = model.plan(for: backup, in: store)
                cancelButton
                Button(plan.isEmpty ? "Nothing to Restore" : "Restore") { model.start(in: store) }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(plan.isEmpty)
            case .restoring:
                cancelButton
            case .finished:
                Button("Done") { dismiss() }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding(16)
    }

    private var cancelButton: some View {
        Button("Cancel") { dismiss() }
            .buttonStyle(.glass)
            .keyboardShortcut(.cancelAction)
            .disabled(model.isBusy)
    }
}
