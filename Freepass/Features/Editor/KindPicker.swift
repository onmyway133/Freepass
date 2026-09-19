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

    private let columns = [GridItem(.adaptive(minimum: 118), spacing: 8)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(VaultItem.Kind.allCases) { kind in
                tile(kind)
            }
        }
        .padding(.vertical, 4)
    }

    private func tile(_ kind: VaultItem.Kind) -> some View {
        let isSelected = selection == kind
        return Button {
            withAnimation(.snappy(duration: 0.2)) { selection = kind }
        } label: {
            VStack(spacing: 6) {
                IconBadge(symbol: kind.symbol, color: kind.color, size: 30)
                Text(kind.title)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                isSelected ? AnyShapeStyle(kind.color.opacity(0.18)) : AnyShapeStyle(.quaternary.opacity(0.4)),
                in: .rect(cornerRadius: 12, style: .continuous)
            )
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemSymbol: .checkmarkCircleFill)
                        .foregroundStyle(kind.color)
                        .padding(5)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .contentShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(kind.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
