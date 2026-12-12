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
                LazyVStack(spacing: 2) {
                    ForEach(VaultItem.Kind.allCases) { kind in
                        KindCard(kind: kind, isSelected: kind == selection) {
                            withAnimation(.snappy(duration: 0.25)) { selection = kind }
                        }
                        .id(kind)
                    }
                }
                .padding(10)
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

    private static let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                IconBadge(symbol: kind.symbol, color: kind.color, size: 28)
                Text(kind.title)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(background, in: Self.shape)
            .contentShape(Self.shape)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .accessibilityLabel(kind.title)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private var background: AnyShapeStyle {
        if isSelected { return AnyShapeStyle(Color.accentColor.opacity(0.2)) }
        return AnyShapeStyle(isHovered ? Color.primary.opacity(0.06) : .clear)
    }
}
