//
//  ItemDetailView+sections.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

extension ItemDetailView {
    struct HeroHeader: View {
        let item: VaultItem
        let folderName: String?
        var vault: Vault?
        @Environment(ClipboardService.self) private var clipboard

        var body: some View {
            HStack(alignment: .top, spacing: 16) {
                ItemIcon(item: item, size: 64)
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title.isEmpty ? "Untitled" : item.title)
                        .font(.title.bold())
                        .textSelection(.enabled)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                    FlowLayout(spacing: 8, lineSpacing: 4) {
                        Label(item.kind.title, systemSymbol: item.kind.symbol)
                        if let vault {
                            Label(vault.name, systemSymbol: vault.icon.symbol)
                        }
                        if let folderName {
                            Label(folderName, systemSymbol: .folder)
                        }
                    }
                    .lineLimit(1)
                    .labelStyle(CompactLabelStyle())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    if !item.tags.isEmpty {
                        TagChips(tags: item.tags)
                    }
                    primaryAction
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.bottom, 4)
        }

        @ViewBuilder
        private var primaryAction: some View {
            if let secret = item.primarySecret {
                let label = item.kind.fieldSpecs.first { $0.key == secret.key }?.label ?? "Secret"
                Button {
                    clipboard.copy(secret.value, label: label, kind: .secret)
                } label: {
                    Label("Copy", systemSymbol: .documentOnDocument)
                }
                .accessibilityLabel("Copy \(label)")
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .fixedSize()
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .help("Copy \(label) (⇧⌘C)")
            }
        }
    }

    struct StatusCards: View {
        let item: VaultItem

        var body: some View {
            FlowLayout(spacing: 12, lineSpacing: 12, fillsRows: true) {
                if let expiresAt = item.expiresAt {
                    card(
                        symbol: expirySymbol, color: expiryColor,
                        title: expiryTitle,
                        detail: expiresAt.formatted(date: .long, time: .omitted)
                    )
                }
                if item.allowsAgentAccess {
                    card(
                        symbol: .cpu, color: .purple,
                        title: "Agent access",
                        detail: "Each request asks for Touch ID"
                    )
                }
            }
        }

        private func card(symbol: SFSymbol, color: Color, title: String, detail: String) -> some View {
            HStack(spacing: 10) {
                IconBadge(symbol: symbol, color: color, size: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.callout.weight(.semibold))
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(color.opacity(0.1), in: .rect(cornerRadius: 14, style: .continuous))
            .accessibilityElement(children: .combine)
        }

        private var expiryTitle: String {
            switch item.expiryStatus() {
            case .expired: "Expired"
            case .expiringSoon(let days): days == 0 ? "Expires today" : "Expires in \(days) day\(days == 1 ? "" : "s")"
            case .valid, .none: "Expires"
            }
        }

        private var expirySymbol: SFSymbol {
            item.expiryStatus() == .expired ? .exclamationmarkTriangleFill : .hourglass
        }

        private var expiryColor: Color {
            switch item.expiryStatus() {
            case .expired: .red
            case .expiringSoon: .orange
            case .valid, .none: .green
            }
        }
    }

    struct MetadataFooter: View {
        let item: VaultItem

        var body: some View {
            HStack(spacing: 16) {
                Label {
                    Text("Modified \(item.updatedAt.formatted(.relative(presentation: .named)))")
                } icon: {
                    Image(systemSymbol: .clockArrowTriangleheadCounterclockwiseRotate90)
                }
                Label {
                    Text("Created \(item.createdAt.formatted(date: .abbreviated, time: .omitted))")
                } icon: {
                    Image(systemSymbol: .calendar)
                }
            }
            .labelStyle(CompactLabelStyle())
            .font(.caption)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
        }
    }
}

struct TagChips: View {
    let tags: [String]

    var body: some View {
        FlowLayout(spacing: 4, lineSpacing: 4) {
            ForEach(tags, id: \.self) { tag in
                Chip(text: tag, symbol: .tagFill, color: Chip.color(forTag: tag))
            }
        }
    }
}
