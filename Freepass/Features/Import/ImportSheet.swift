//
//  ImportSheet.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ImportSheet: View {
    @Bindable var model: ImportModel
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Form {
                hero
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
        .frame(width: 500, height: 560)
        .interactiveDismissDisabled(model.isBusy)
    }

    @ViewBuilder
    private var content: some View {
        switch model.stage {
        case .choosing:
            SourceSection()
        case .reading:
            progress("Reading \(model.fileName)…")
        case .review(let batch):
            ReviewSections(batch: batch, plan: model.plan(for: batch, in: store), vaultID: $model.vaultID)
        case .importing(let done, let total):
            Section {
                ProgressView(value: Double(done), total: Double(max(total, 1))) {
                    Text("Adding \(done) of \(total)…")
                        .monospacedDigit()
                }
                .padding(.vertical, 6)
            }
        case .finished(_, let batch):
            FinishedSections(batch: batch, fileURL: model.fileURL)
        }
    }

    private var hero: some View {
        Section {
            HStack(spacing: 12) {
                IconBadge(symbol: heroSymbol, color: isFinished ? .green : .blue, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(heroTitle)
                        .font(.headline)
                    Text(heroDetail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func progress(_ title: String) -> some View {
        Section {
            HStack(spacing: 10) {
                ProgressView().controlSize(.small)
                Text(title)
            }
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            switch model.stage {
            case .choosing, .reading:
                cancelButton
                Button("Choose File…") { model.chooseFile() }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(model.isBusy)
            case .review(let batch):
                let count = model.plan(for: batch, in: store).items.count
                cancelButton
                Button(count == 0 ? "Nothing to Import" : "Import \(ImportText.items(count))") { model.start(in: store) }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(count == 0)
            case .importing:
                cancelButton
                    .disabled(true)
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
    }

    private var isFinished: Bool {
        if case .finished = model.stage { return true }
        return false
    }

    private var heroSymbol: SFSymbol {
        isFinished ? .checkmark : .squareAndArrowDownFill
    }

    private var heroTitle: String {
        switch model.stage {
        case .finished(let plan, _): "Imported \(ImportText.items(plan.items.count))"
        case .review(let batch): "Import from \(batch.source)"
        default: "Import from Another App"
        }
    }

    private var heroDetail: String {
        switch model.stage {
        case .choosing: "Export a file there first, then choose it here. It never leaves your Mac."
        case .finished(let plan, _): "Added to \(store.vault(id: model.vaultID)?.name ?? "your vault")\(plan.duplicates > 0 ? ", \(plan.duplicates) already there" : "")."
        default: model.fileName
        }
    }
}

enum ImportText {
    static func items(_ count: Int) -> String {
        count == 1 ? "1 Item" : "\(count) Items"
    }
}
