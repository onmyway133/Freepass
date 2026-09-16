//
//  FieldRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct FieldRow: View {
    let label: String
    let value: String
    let style: VaultItem.Field.Style
    @Environment(ClipboardService.self) private var clipboard
    @State private var isRevealed = false
    @State private var isHovered = false

    var body: some View {
        LabeledContent {
            HStack(spacing: 8) {
                valueText
                Spacer(minLength: 0)
                actions
            }
        } label: {
            Text(label)
        }
        .onHover { isHovered = $0 }
    }

    @ViewBuilder
    private var valueText: some View {
        if style.isSecret, !isRevealed {
            Text(String(repeating: "•", count: min(max(value.count, 8), 16)))
                .foregroundStyle(.secondary)
                .accessibilityLabel("Hidden \(label)")
        } else if style == .url, let url = URL(string: value.contains("://") ? value : "https://\(value)") {
            Link(value, destination: url)
                .lineLimit(1)
        } else {
            Text(displayValue)
                .font(style.isSecret ? .body.monospaced() : .body)
                .textSelection(.enabled)
                .lineLimit(style == .multiline ? nil : 1)
        }
    }

    private var displayValue: String {
        guard style == .cardNumber else { return value }
        let digits = value.filter(\.isNumber)
        return stride(from: 0, to: digits.count, by: 4).map { start in
            let begin = digits.index(digits.startIndex, offsetBy: start)
            let end = digits.index(begin, offsetBy: 4, limitedBy: digits.endIndex) ?? digits.endIndex
            return String(digits[begin..<end])
        }.joined(separator: " ")
    }

    private var actions: some View {
        HStack(spacing: 4) {
            if style.isSecret {
                Button {
                    isRevealed.toggle()
                } label: {
                    Image(systemSymbol: isRevealed ? .eyeSlash : .eye)
                }
                .help(isRevealed ? "Hide" : "Reveal")
                .accessibilityLabel(isRevealed ? "Hide \(label)" : "Reveal \(label)")
            }
            Button {
                clipboard.copy(value, label: label, kind: style.isSecret ? .secret : .plain)
            } label: {
                Image(systemSymbol: .documentOnDocument)
            }
            .help("Copy \(label)")
            .accessibilityLabel("Copy \(label)")
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .controlSize(.small)
        .opacity(isHovered || isRevealed ? 1 : 0.5)
    }
}
