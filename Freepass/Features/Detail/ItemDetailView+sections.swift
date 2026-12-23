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
        let folder: Folder?
        var vault: Vault?
        @Environment(VaultStore.self) private var store
        @Environment(ClipboardService.self) private var clipboard

        var body: some View {
            VStack(spacing: 12) {
                ItemIcon(item: item, size: 72)
                VStack(spacing: 3) {
                    Text(item.title.isEmpty ? "Untitled" : item.title)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(item.kind.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if hasPlace {
                    FlowLayout(spacing: 6, lineSpacing: 6, centersRows: true) {
                        if let vault {
                            HeroChip(text: vault.name, symbol: vault.icon.symbol, color: vault.tint.color)
                        }
                        if let folder {
                            HeroChip(text: folder.name, symbol: .folderFill, color: folder.color)
                        }
                        ForEach(item.tags, id: \.self) { tag in
                            HeroChip(text: tag, symbol: .circleFill, color: store.color(forTag: tag))
                        }
                    }
                }
                actions
                    .padding(.top, 2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }

        private var hasPlace: Bool {
            vault != nil || folder != nil || !item.tags.isEmpty
        }

        private var actions: some View {
            HStack(spacing: 8) {
                if let secret = item.primarySecret {
                    let label = item.kind.fieldSpecs.first { $0.key == secret.key }?.label ?? "Secret"
                    Button {
                        clipboard.copy(secret.value, label: label, kind: .secret)
                    } label: {
                        Label("Copy \(label)", systemSymbol: .documentOnDocument)
                    }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut("c", modifiers: [.command, .shift])
                    .help("Copy \(label) (⇧⌘C)")
                }
                if let url = item.websiteURL {
                    Button {
                        NSWorkspace.shared.open(url)
                    } label: {
                        Label("Open", systemSymbol: .safari)
                    }
                    .buttonStyle(.glass)
                    .help("Open \(url.host() ?? "website")")
                }
            }
            .buttonBorderShape(.capsule)
            .fixedSize()
        }
    }

    struct HeroChip: View {
        let text: String
        let symbol: SFSymbol
        let color: Color

        var body: some View {
            Label(text, systemSymbol: symbol)
                .labelStyle(CompactLabelStyle())
                .font(.callout.weight(.medium))
                .lineLimit(1)
                .foregroundStyle(color)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(color.opacity(0.14), in: .capsule)
                .fixedSize()
        }
    }

    struct StatusRows: View {
        let item: VaultItem

        var body: some View {
            Group {
                if let expiresAt = item.expiresAt {
                    card(
                        symbol: expirySymbol, color: expiryColor,
                        title: expiryTitle,
                        detail: expiresAt.formatted(date: .long, time: .omitted)
                    )
                }
                if Edition.supportsAgents, item.allowsAgentAccess {
                    card(
                        symbol: .cpu, color: .cyan,
                        title: "Agent access",
                        detail: "Each request asks for Touch ID"
                    )
                }
            }
        }

        private func card(symbol: SFSymbol, color: Color, title: String, detail: String) -> some View {
            HStack(spacing: 10) {
                IconBadge(symbol: symbol, color: color, size: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).fontWeight(.medium)
                    Text(detail).font(.callout).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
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

    struct SecureNoteRow: View {
        let text: String
        @Environment(ClipboardService.self) private var clipboard
        @State private var isRevealed = false

        var body: some View {
            HStack(alignment: .top, spacing: 8) {
                if isRevealed {
                    Text(text)
                        .textSelection(.enabled)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(String(repeating: "•", count: 24))
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Secure note hidden")
                }
                Spacer(minLength: 0)
                HStack(spacing: 4) {
                    Button {
                        withAnimation(.snappy(duration: 0.25)) { isRevealed.toggle() }
                    } label: {
                        Image(systemSymbol: isRevealed ? .eyeSlash : .eye)
                    }
                    .help(isRevealed ? "Hide" : "Reveal")
                    .accessibilityLabel(isRevealed ? "Hide secure note" : "Reveal secure note")
                    Button {
                        clipboard.copy(text, label: "Secure Note", kind: .secret)
                    } label: {
                        Image(systemSymbol: .documentOnDocument)
                    }
                    .help("Copy Secure Note")
                    .accessibilityLabel("Copy secure note")
                }
                .formIconButton()
                .foregroundStyle(.secondary)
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
