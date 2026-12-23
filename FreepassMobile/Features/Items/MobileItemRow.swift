//
//  MobileItemRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct MobileItemRow: View {
    let item: VaultItem
    var vault: Vault?
    var isSelected = false

    var body: some View {
        HStack(spacing: 14) {
            ItemTile(item: item)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title.isEmpty ? "Untitled" : item.title)
                    .fontWeight(.medium)
                    .lineLimit(1)
                if !item.subtitle.isEmpty {
                    Text(item.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 6)
            expiry
            if let vault {
                FluentEmoji(vault.icon.emoji, size: 20)
                    .accessibilityHidden(false)
                    .accessibilityLabel(vault.name)
            }
        }
        .padding(12)
        .background(isSelected ? Color.accentColor.opacity(0.2) : .clear, in: .rect(cornerRadius: 20, style: .continuous))
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20, style: .continuous))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private var expiry: some View {
        switch item.expiryStatus() {
        case .expired: badge("Expired", "warning", .red)
        case .expiringSoon(let days): badge(days == 0 ? "Today" : "\(days)d", "alarm_clock", .orange)
        case .none, .valid: EmptyView()
        }
    }

    private func badge(_ text: String, _ emoji: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            FluentEmoji(emoji, size: 14)
            Text(text)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.16), in: .capsule)
        .fixedSize()
    }
}
