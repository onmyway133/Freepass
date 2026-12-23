//
//  ExportSheet.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ExportSheet: View {
    @Bindable var model: ExportModel
    @Environment(VaultStore.self) private var store
    @Environment(ClipboardService.self) private var clipboard
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Form {
                if case .finished(let url, let count) = model.stage {
                    SheetHero(symbol: .checkmark, color: .green, title: "Exported \(ImportText.items(count))", detail: url.lastPathComponent)
                    finishedSection(url)
                } else {
                    SheetHero(
                        symbol: .lockDocumentFill, title: "Export All Data",
                        detail: "Saves everything in Freepass to one encrypted file."
                    )
                    contentsSection
                    passphraseSection
                }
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
        .frame(width: 500, height: 520)
        .interactiveDismissDisabled(model.isBusy)
    }

    private var contentsSection: some View {
        Section {
            LabeledContent("Items", value: store.items.count, format: .number)
            LabeledContent("Vaults", value: store.vaults.count, format: .number)
            LabeledContent("Folders", value: store.folders.count, format: .number)
            LabeledContent("Tags", value: store.allTagNames.count, format: .number)
            if store.unreadableCount > 0 {
                Label(
                    store.unreadableCount == 1
                        ? "1 entry in the keychain can't be read and won't be exported."
                        : "\(store.unreadableCount) entries in the keychain can't be read and won't be exported.",
                    systemSymbol: .exclamationmarkTriangleFill
                )
                .foregroundStyle(.orange)
            }
        }
    }

    private var passphraseSection: some View {
        Section {
            HStack {
                TextField("Passphrase", text: $model.passphrase)
                    .font(.body.monospaced())
                    .labelsHidden()
                Button("New Passphrase", systemSymbol: .arrowClockwise) {
                    model.passphrase = PassphraseSeal.suggestedPassphrase()
                }
                .labelStyle(.iconOnly)
                .formIconButton()
                .help("Suggest another passphrase")
                Button("Copy Passphrase", systemSymbol: .documentOnDocument) {
                    copyPassphrase()
                }
                .labelStyle(.iconOnly)
                .formIconButton()
                .help("Copy Passphrase")
            }
            .disabled(model.isBusy)
        } header: {
            Text("Passphrase")
        } footer: {
            Text("You need this to open the file, and Freepass can't recover it. Write it down or keep it somewhere other than Freepass.")
        }
    }

    private func finishedSection(_ url: URL) -> some View {
        Section {
            HStack(spacing: 10) {
                IconBadge(symbol: .keyFill, color: .orange, size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Keep the passphrase safe").fontWeight(.medium)
                    Text("Without it, nobody can open this file.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Button("Copy") { copyPassphrase() }
                    .formButton()
            }
            HStack(spacing: 10) {
                IconBadge(symbol: .folderFill, color: .blue, size: 28)
                Text("Store the file in a safe place").fontWeight(.medium)
                Spacer(minLength: 0)
                Button("Show in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
                .formButton()
            }
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            if case .finished = model.stage {
                Button("Done") { dismiss() }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
            } else {
                Button("Cancel") { dismiss() }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
                    .disabled(model.isBusy)
                Button {
                    model.start(from: store, chooseDestination: ExportModel.chooseDestination)
                } label: {
                    if model.isBusy {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("Export…")
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!model.canExport)
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding(16)
    }

    private func copyPassphrase() {
        clipboard.copy(model.passphrase, label: "Passphrase", kind: .secret)
    }
}
