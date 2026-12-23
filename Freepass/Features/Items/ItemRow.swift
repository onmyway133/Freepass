//
//  ItemRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ItemRow: View {
    let item: VaultItem
    let folderName: String?
    var vault: Vault?
    let isSelected: Bool
    @State private var isHovered = false
    @Environment(VaultStore.self) private var store

    var body: some View {
        HStack(spacing: 12) {
            ItemIcon(item: item, size: 42)
                .shadow(color: item.kind.color.opacity(isSelected ? 0.4 : 0.18), radius: isSelected ? 6 : 3, y: 2)
            titles
                .layoutPriority(1)
            Spacer(minLength: 6)
            badges
                .opacity(isHovered ? 0 : 1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .overlay(alignment: .trailing) {
            if isHovered {
                RowQuickActions(item: item)
                    .padding(.trailing, 10)
                    .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing)))
            }
        }
        .background(background, in: .rect(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(isSelected || isHovered ? 0.08 : 0.03), radius: isHovered ? 8 : 4, y: isHovered ? 3 : 1)
        .scaleEffect(isHovered && !isSelected ? 1.01 : 1)
        .contentShape(.rect(cornerRadius: 14, style: .continuous))
        .onHover { isHovered = $0 }
        .animation(.snappy(duration: 0.2), value: isSelected)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                Text(item.title.isEmpty ? "Untitled" : item.title)
                    .font(.body)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                if item.isFavorite {
                    Image(systemSymbol: .starFill)
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                }
            }
            detailLine
            chips
        }
    }

    private var detailLine: some View {
        HStack(spacing: 6) {
            if !item.subtitle.isEmpty {
                Text(item.subtitle)
                    .lineLimit(1)
                    .layoutPriority(1)
            } else if let folderName {
                Label(folderName, systemSymbol: .folder)
                    .labelStyle(CompactLabelStyle())
                    .lineLimit(1)
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var chips: some View {
        if vault != nil || !item.tags.isEmpty {
            FlowLayout(spacing: 4, lineSpacing: 4) {
                if let vault {
                    Chip(text: vault.name, symbol: vault.icon.symbol, color: vault.tint.color)
                }
                if let tag = item.tags.first {
                    Chip(text: item.tags.count > 1 ? "\(tag) +\(item.tags.count - 1)" : tag,
                         symbol: .circleFill, color: store.color(forTag: tag))
                }
            }
        }
    }

    private var badges: some View {
        HStack(spacing: 6) {
            if item.allowsAgentAccess {
                StatusDot(symbol: .cpu, color: .cyan, help: "Agents can request this with Touch ID")
            }
            ExpiryBadge(status: item.expiryStatus())
        }
    }

    private var background: AnyShapeStyle {
        if isSelected {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [Color.accentColor.opacity(0.24), Color.accentColor.opacity(0.1)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
        }
        return AnyShapeStyle(.background.secondary.opacity(isHovered ? 1 : 0.6))
    }

    private var accessibilityText: String {
        var parts = [item.title, item.kind.title, item.subtitle]
        if let folderName { parts.append("in \(folderName)") }
        if item.isFavorite { parts.append("favorite") }
        switch item.expiryStatus() {
        case .expired: parts.append("expired")
        case .expiringSoon(let days): parts.append("expires in \(days) days")
        default: break
        }
        return parts.filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

struct RowQuickActions: View {
    let item: VaultItem
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        GlassEffectContainer(spacing: 4) {
            HStack(spacing: 4) {
                if item.kind == .login, !item[.username].isEmpty {
                    action(.person, "Copy Username") {
                        clipboard.copy(item[.username], label: "Username", kind: .plain)
                    }
                }
                if let secret = item.primarySecret {
                    let label = item.kind.fieldSpecs.first { $0.key == secret.key }?.label ?? "Secret"
                    action(.key, "Copy \(label)") {
                        clipboard.copy(secret.value, label: label, kind: .secret)
                    }
                }
                if let otp = item.oneTimePassword {
                    action(.clockBadgeCheckmark, "Copy Verification Code") {
                        clipboard.copy(otp.code(), label: "Verification Code", kind: .secret)
                    }
                }
                if let url = item.websiteURL {
                    action(.safari, "Open Website") { NSWorkspace.shared.open(url) }
                }
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.small)
        }
    }

    private func action(_ symbol: SFSymbol, _ title: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Image(systemSymbol: symbol)
        }
        .help(title)
        .accessibilityLabel(title)
    }
}

struct Chip: View {
    let text: String
    var symbol: SFSymbol?
    let color: Color

    var body: some View {
        HStack(spacing: 3) {
            if let symbol {
                Image(systemSymbol: symbol)
                    .font(.system(size: 8, weight: .bold))
            }
            Text(text)
                .lineLimit(1)
        }
        .fixedSize()
        .font(.caption2.weight(.semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.14), in: .capsule)
    }

    private static let palette: [Color] = [.pink, .orange, .green, .teal, .blue, .cyan, .red, .brown]

    static func automaticColor(forTag tag: String) -> Color {
        palette[ItemIcon.stableIndex(for: tag.lowercased(), count: palette.count)]
    }
}

extension VaultStore {
    func color(forTag tag: String) -> Color {
        tint(forTag: tag)?.color ?? Chip.automaticColor(forTag: tag)
    }
}

struct StatusDot: View {
    let symbol: SFSymbol
    let color: Color
    let help: String

    var body: some View {
        Image(systemSymbol: symbol)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(color)
            .frame(width: 20, height: 20)
            .background(color.opacity(0.15), in: .circle)
            .help(help)
            .accessibilityLabel(help)
    }
}

struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}
