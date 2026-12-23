//
//  OneTimeCodeRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct OneTimeCodeRow: View {
    let label: String
    let otp: OneTimePassword
    @Environment(ClipboardService.self) private var clipboard
    @State private var isHovered = false
    @State private var didCopy = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let code = otp.code(at: context.date)
            let remaining = otp.secondsRemaining(at: context.date)
            LabeledContent(label) {
                HStack(spacing: 8) {
                    Text(OneTimePassword.formatted(code))
                        .font(.body.monospacedDigit().weight(.medium))
                        .foregroundStyle(remaining <= 5 ? AnyShapeStyle(.red) : AnyShapeStyle(.primary))
                        .contentTransition(.numericText())
                        .animation(.snappy, value: code)
                        .textSelection(.enabled)
                    CountdownRing(remaining: remaining, period: otp.period, size: 20)
                    Button { copy(code) } label: {
                        Image(systemSymbol: didCopy ? .checkmark : .documentOnDocument)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .formIconButton()
                    .foregroundStyle(.secondary)
                    .opacity(isHovered || didCopy ? 1 : 0)
                    .help("Copy \(label)")
                    .accessibilityLabel("Copy \(label)")
                }
            }
            .contentShape(.rect)
            .onTapGesture { copy(code) }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(label), \(code.map(String.init).joined(separator: " ")), \(remaining) seconds left")
        }
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.15), value: isHovered)
    }

    private func copy(_ code: String) {
        clipboard.copy(code, label: label, kind: .secret)
        didCopy = true
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            didCopy = false
        }
    }
}
