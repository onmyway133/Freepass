//
//  RevisionRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct RevisionRow: View {
    let entry: VaultStore.HistoryEntry
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                IconBadge(symbol: .clockArrowTriangleheadCounterclockwiseRotate90, color: .teal, size: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.changed.formatted(.list(type: .and)))
                        .fontWeight(.medium)
                        .lineLimit(2)
                    Text("Changed \(entry.revision.replacedAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(8)
            .background(background, in: .rect(cornerRadius: 12, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var background: Color {
        if isSelected { return .accentColor.opacity(0.18) }
        return isHovered ? .primary.opacity(0.06) : .clear
    }
}
