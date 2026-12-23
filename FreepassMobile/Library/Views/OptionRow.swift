//
//  OptionRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct OptionRow: View {
    let title: String
    var subtitle: String?
    var emoji: String?
    var color: Color?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                OptionMark(emoji: emoji, color: color, size: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .foregroundStyle(.primary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 12)
                if isSelected {
                    Image(systemSymbol: .checkmark)
                        .font(.callout.bold())
                        .foregroundStyle(.tint)
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 46)
            .background(isSelected ? Color.accentColor.opacity(0.16) : .clear, in: .rect(cornerRadius: 14, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct OptionMark: View {
    let emoji: String?
    let color: Color?
    let size: CGFloat

    var body: some View {
        if let emoji {
            FluentEmoji(emoji, size: size)
        } else if let color {
            Circle()
                .fill(color)
                .frame(width: size * 0.6, height: size * 0.6)
                .accessibilityHidden(true)
        }
    }
}
