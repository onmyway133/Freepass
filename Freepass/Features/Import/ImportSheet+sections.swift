//
//  ImportSheet+sections.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

extension ImportSheet {
    struct SourceSection: View {
        var body: some View {
            Section {
                row(.lockCircleFill, .blue, "1Password", "File > Export, then pick the 1PUX format.")
                row(.keyFill, .gray, "Apple Passwords", "File > Export All Passwords to File.")
                row(.shieldFill, .indigo, "Bitwarden", "Export your vault as .json or .zip, without encryption.")
                row(.lockShieldFill, .teal, "Uplock", "File > Export Data, then pick the ZIP format.")
                row(.tablecellsFill, .green, "Other apps and browsers", "A .csv file with a password column.")
            } footer: {
                Text("Passkeys and attached files can't be imported. Keep the other app until you've moved those.")
            }
        }

        private func row(_ symbol: SFSymbol, _ color: Color, _ title: String, _ detail: String) -> some View {
            HStack(spacing: 10) {
                IconBadge(symbol: symbol, color: color, size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).fontWeight(.medium)
                    Text(detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    struct ReviewSections: View {
        let batch: ImportBatch
        let plan: ImportPlan
        @Binding var vaultID: Vault.ID

        var body: some View {
            Section {
                LabeledContent("Import into") {
                    VaultPicker(vaultID: $vaultID)
                }
                if !plan.folders.isEmpty {
                    LabeledContent("New folders", value: plan.folders.count, format: .number)
                }
                if plan.duplicates > 0 {
                    LabeledContent("Already in this vault, skipped", value: plan.duplicates, format: .number)
                }
            }
            if !counts.isEmpty {
                Section("New Items") {
                    ForEach(counts, id: \.kind) { entry in
                        LabeledContent {
                            Text(entry.count, format: .number)
                                .monospacedDigit()
                        } label: {
                            HStack(spacing: 10) {
                                IconBadge(symbol: entry.kind.symbol, color: entry.kind.color, size: 24)
                                Text(entry.kind.pluralTitle)
                            }
                        }
                    }
                }
            }
            SkippedSection(batch: batch)
        }

        private var counts: [(kind: VaultItem.Kind, count: Int)] {
            let groups = Dictionary(grouping: plan.items, by: \.kind)
            return VaultItem.Kind.allCases.compactMap { kind in
                groups[kind].map { (kind, $0.count) }
            }
        }
    }

    struct FinishedSections: View {
        let batch: ImportBatch
        let fileURL: URL?

        var body: some View {
            Section {
                HStack(spacing: 10) {
                    IconBadge(symbol: .trashFill, color: .red, size: 28)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Delete the exported file").fontWeight(.medium)
                        Text("Anyone who opens it can read your passwords.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    if let fileURL {
                        Button("Show in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting([fileURL])
                        }
                        .formButton()
                    }
                }
            }
            SkippedSection(batch: batch)
        }
    }

    struct SkippedSection: View {
        let batch: ImportBatch

        var body: some View {
            if batch.skippedPasskeys + batch.skippedAttachments > 0 {
                Section {
                    if batch.skippedPasskeys > 0 {
                        LabeledContent("Passkeys", value: batch.skippedPasskeys, format: .number)
                    }
                    if batch.skippedAttachments > 0 {
                        LabeledContent("Attached files", value: batch.skippedAttachments, format: .number)
                    }
                } header: {
                    Text("Can't Be Imported")
                } footer: {
                    Text("These stay in \(batch.source). Keep it until you've moved them.")
                }
            }
        }
    }
}

private struct VaultPicker: View {
    @Binding var vaultID: Vault.ID
    @Environment(VaultStore.self) private var store
    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            if let vault = store.vault(id: vaultID) {
                Label(vault.name, systemSymbol: vault.icon.symbol)
                    .labelStyle(CompactLabelStyle())
            }
        }
        .formButton()
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(store.vaults) { vault in
                        TagRow(
                            title: vault.name, symbol: vault.icon.symbol, color: vault.tint.color,
                            isSelected: vault.id == vaultID
                        ) {
                            vaultID = vault.id
                            isPresented = false
                        }
                    }
                }
                .padding(10)
            }
            .scrollIndicators(.never)
            .frame(width: 220)
            .frame(maxHeight: 260)
        }
    }
}
