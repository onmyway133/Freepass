//
//  KindList.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct KindList: View {
    @Binding var selection: VaultItem.Kind

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(VaultItem.Kind.allCases) { kind in
                        KindCard(kind: kind, isSelected: kind == selection) {
                            withAnimation(.snappy(duration: 0.25)) { selection = kind }
                        }
                        .id(kind)
                    }
                }
                .padding(12)
            }
            .onAppear { proxy.scrollTo(selection, anchor: .center) }
        }
        .scrollIndicators(.never)
        .frame(width: 230)
        .background(.background.secondary)
    }
}

private struct KindCard: View {
    let kind: VaultItem.Kind
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    private static let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        Button(action: action) {
            Text(kind.title)
                .font(.headline)
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 14)
                .padding(.trailing, 78)
                .frame(height: 64)
                .background(alignment: .trailing) {
                    Image(systemSymbol: kind.symbol)
                        .font(.system(size: 60, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
                        .rotationEffect(.degrees(-14))
                        .offset(x: 14, y: 10)
                        .scaleEffect(isHovered || isSelected ? 1.08 : 1, anchor: .trailing)
                }
                .background(kind.color.gradient)
                .clipShape(Self.shape)
                .saturation(isSelected || isHovered ? 1 : 0.75)
                .opacity(isSelected ? 1 : (isHovered ? 0.95 : 0.8))
                .shadow(color: kind.color.opacity(isSelected ? 0.45 : 0), radius: 8, y: 3)
                .scaleEffect(isSelected ? 1 : 0.97)
                .contentShape(Self.shape)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .accessibilityLabel(kind.title)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
