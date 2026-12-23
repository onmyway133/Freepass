//
//  MobileFieldRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct MobileFieldRow: View {
    let label: String
    let value: String
    let style: VaultItem.Field.Style
    @Environment(ClipboardService.self) private var clipboard
    @State private var isRevealed = false

    var body: some View {
        HStack(spacing: 12) {
            Button(action: copy) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    valueText
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(style.isSecret && !isRevealed ? "\(label), hidden" : "\(label), \(displayValue)")
            .accessibilityHint("Copies it")
            if style.isSecret {
                Button(isRevealed ? "Hide \(label)" : "Reveal \(label)", systemImage: isRevealed ? "eye.slash" : "eye") {
                    withAnimation(.snappy) { isRevealed.toggle() }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
            }
        }
    }

    @ViewBuilder
    private var valueText: some View {
        if style.isSecret, !isRevealed {
            Text(String(repeating: "•", count: 10))
        } else {
            Text(displayValue)
                .font(style.isSecret ? .body.monospaced() : .body)
                .foregroundStyle(style == .url ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var displayValue: String {
        if style == .date, let date = VaultItem.fieldDateFormatter().date(from: value) {
            return date.formatted(date: .long, time: .omitted)
        }
        guard style == .cardNumber else { return value }
        let digits = Array(value.filter(\.isNumber))
        return stride(from: 0, to: digits.count, by: 4)
            .map { String(digits[$0..<min($0 + 4, digits.count)]) }
            .joined(separator: " ")
    }

    private func copy() {
        clipboard.copy(value, label: label, kind: style.isSecret ? .secret : .plain)
    }
}
