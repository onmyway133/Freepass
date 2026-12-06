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

    private static let iconSize: CGFloat = 76
    private static let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    var body: some View {
        titles
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.trailing, Self.iconSize * 0.72)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(minHeight: 84)
            .background(alignment: .trailing) { bigIcon }
            .background(background)
            .clipShape(Self.shape)
            .overlay(alignment: .trailing) {
                if isHovered {
                    RowQuickActions(item: item)
                        .padding(.trailing, 10)
                        .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing)))
                }
            }
            .shadow(color: tint.opacity(isHovered ? 0.22 : 0.1), radius: isHovered ? 10 : 5, y: isHovered ? 4 : 2)
            .scaleEffect(isHovered && !isSelected ? 1.01 : 1)
            .contentShape(Self.shape)
        .onHover { isHovered = $0 }
        .animation(.snappy(duration: 0.2), value: isSelected)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
    }

    private var bigIcon: some View {
        ItemIcon(item: item, size: Self.iconSize, showsKindBadge: false)
            .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
            .rotationEffect(.degrees(-12))
            .offset(x: Self.iconSize * 0.22, y: 6)
            .scaleEffect(isHovered ? 1.06 : 1, anchor: .trailing)
            .opacity(isHovered ? 0.35 : 1)
    }

    private var tint: Color {
        ItemIcon(item: item).color
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 3) {
            if hasBadges {
                badges
                    .padding(.bottom, 2)
            }
            HStack(spacing: 5) {
                Text(item.title.isEmpty ? "Untitled" : item.title)
                    .font(.body.weight(.medium))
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
                         symbol: .tagFill, color: Chip.color(forTag: tag))
                }
            }
        }
    }

    private var hasBadges: Bool {
        item.allowsAgentAccess || item.expiryStatus() == .expired || {
            if case .expiringSoon = item.expiryStatus() { return true }
            return false
        }()
    }

    private var badges: some View {
        HStack(spacing: 6) {
            if item.allowsAgentAccess {
                StatusDot(symbol: .cpu, color: .purple, help: "Agents can request this with Touch ID")
            }
            ExpiryBadge(status: item.expiryStatus())
        }
    }

    private var background: some View {
        let wash = isSelected ? Color.accentColor : tint
        return ZStack {
            Rectangle().fill(.background.secondary)
            LinearGradient(
                colors: [wash.opacity(isSelected ? 0.3 : 0.07), wash.opacity(isSelected ? 0.5 : 0.24)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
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

    private static let palette: [Color] = [.pink, .orange, .green, .teal, .blue, .indigo, .purple, .brown]

    static func color(forTag tag: String) -> Color {
        palette[ItemIcon.stableIndex(for: tag.lowercased(), count: palette.count)]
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
