//
//  CodeRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct CodeRow: View {
    let label: String
    let otp: OneTimePassword
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let code = otp.code(at: context.date)
            let remaining = otp.secondsRemaining(at: context.date)
            Button {
                clipboard.copy(code, label: label, kind: .secret)
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(label)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(OneTimePassword.formatted(code))
                            .font(.title2.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(remaining <= 5 ? .red : .primary)
                            .contentTransition(.numericText())
                            .animation(.snappy, value: code)
                    }
                    Spacer()
                    CountdownRing(remaining: remaining, period: otp.period, size: 32)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(label), \(code.map(String.init).joined(separator: " ")), \(remaining) seconds left")
            .accessibilityAddTraits(.isButton)
        }
    }
}
