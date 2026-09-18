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
        @Environment(ClipboardService.self) private var clipboard

        var body: some View {
            HStack(alignment: .center, spacing: 16) {
                ItemIcon(item: item, size: 64)
                VStack(alignment: .leading, spacing: 5) {
                    Text(item.title.isEmpty ? "Untitled" : item.title)
                        .font(.title.bold())
                        .textSelection(.enabled)
                        .lineLimit(2)
                    HStack(spacing: 8) {
                        Label(item.kind.title, systemSymbol: item.kind.symbol)
                        if let folderName {
                            Label(folderName, systemSymbol: .folder)
                        }
                    }
                    .labelStyle(CompactLabelStyle())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    if !item.tags.isEmpty {
                        TagChips(tags: item.tags)
                    }
                }
                Spacer(minLength: 12)
                primaryAction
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
                    Label("Copy \(label)", systemSymbol: .documentOnDocument)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .help("Copy \(label) (⇧⌘C)")
            }
        }
    }

    struct StatusCards: View {
        let item: VaultItem

        var body: some View {
            HStack(spacing: 12) {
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
            .frame(maxWidth: .infinity)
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
        HStack(spacing: 4) {
            ForEach(tags, id: \.self) { tag in
                Text("#\(tag)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.tint)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(.tint.opacity(0.12), in: .capsule)
            }
        }
    }
}
