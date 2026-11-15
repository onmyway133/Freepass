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
    @State private var didCopy = false

    var body: some View {
        LabeledContent(label) {
            HStack(spacing: 8) {
                valueText
                actions
            }
        }
        .contentShape(.rect)
        .onHover { isHovered = $0 }
        .onTapGesture(count: 1) { copy() }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var valueText: some View {
        if style.isSecret, !isRevealed {
            Text(String(repeating: "•", count: min(max(value.count, 8), 18)))
                .foregroundStyle(.secondary)
                .accessibilityLabel("\(label) hidden")
        } else if style == .url, let url = URL(string: value.contains("://") ? value : "https://\(value)") {
            Link(value, destination: url)
                .lineLimit(1)
        } else {
            Text(displayValue)
                .font(style.isSecret ? .body.monospaced() : .body)
                .textSelection(.enabled)
                .multilineTextAlignment(.trailing)
                .lineLimit(style == .multiline || style == .secretMultiline ? nil : 1)
                .truncationMode(.middle)
        }
    }

    private var displayValue: String {
        if style == .date, let date = VaultItem.fieldDateFormatter().date(from: value) {
            return date.formatted(date: .long, time: .omitted)
        }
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
            Button(action: copy) {
                Image(systemSymbol: didCopy ? .checkmark : .documentOnDocument)
                    .contentTransition(.symbolEffect(.replace))
            }
            .help("Copy \(label)")
            .accessibilityLabel("Copy \(label)")
        }
        .buttonStyle(.borderless)
        .foregroundStyle(.secondary)
        .opacity(isHovered || isRevealed || didCopy ? 1 : 0)
        .animation(.easeOut(duration: 0.15), value: isHovered)
    }

    private func copy() {
        clipboard.copy(value, label: label, kind: style.isSecret ? .secret : .plain)
        didCopy = true
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            didCopy = false
        }
    }
}
