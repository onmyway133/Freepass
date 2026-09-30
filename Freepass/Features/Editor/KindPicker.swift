//
//  KindPicker.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct KindPicker: View {
    @Binding var selection: VaultItem.Kind

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 10)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(VaultItem.Kind.allCases) { kind in
                KindTile(kind: kind, isSelected: selection == kind) {
                    withAnimation(.snappy(duration: 0.22)) { selection = kind }
                }
            }
        }
        .padding(.vertical, 6)
    }
}

private struct KindTile: View {
    let kind: VaultItem.Kind
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                icon
                Text(kind.title)
                    .font(.callout.weight(isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? AnyShapeStyle(kind.color) : AnyShapeStyle(.primary))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 6)
            .contentShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .background(tileFill, in: .rect(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    isSelected ? AnyShapeStyle(kind.color.opacity(0.9)) : AnyShapeStyle(.separator.opacity(0.6)),
                    lineWidth: isSelected ? 2 : 1
                )
        }
        .shadow(color: .black.opacity(isHovered || isSelected ? 0.1 : 0.04), radius: 6, y: 2)
        .scaleEffect(isHovered && !isSelected ? 1.03 : 1)
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .accessibilityLabel(kind.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var tileFill: AnyShapeStyle {
        isSelected ? AnyShapeStyle(kind.color.opacity(0.14)) : AnyShapeStyle(.background.secondary)
    }

    private var icon: some View {
        Image(systemSymbol: kind.symbol)
            .font(.system(size: 26, weight: .semibold))
            .foregroundStyle(.white)
            .symbolEffect(.bounce, value: isSelected)
            .frame(width: 52, height: 52)
            .background(kind.color.gradient, in: .rect(cornerRadius: 15, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(.white.opacity(0.3), lineWidth: 1)
            }
            .shadow(color: kind.color.opacity(isSelected ? 0.45 : 0.2), radius: isSelected ? 8 : 4, y: 3)
    }
}
