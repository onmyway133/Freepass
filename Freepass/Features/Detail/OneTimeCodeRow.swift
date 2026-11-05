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
            HStack(spacing: 12) {
                Image(systemSymbol: .clockBadgeCheckmark)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(OneTimePassword.formatted(code))
                        .font(.title2.monospacedDigit().weight(.medium))
                        .foregroundStyle(remaining <= 5 ? AnyShapeStyle(.red) : AnyShapeStyle(.primary))
                        .contentTransition(.numericText())
                        .animation(.snappy, value: code)
                        .textSelection(.enabled)
                }
                Spacer(minLength: 8)
                CountdownRing(remaining: remaining, period: otp.period)
                Button { copy(code) } label: {
                    Image(systemSymbol: didCopy ? .checkmark : .documentOnDocument)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .imageScale(.large)
                .opacity(isHovered || didCopy ? 1 : 0)
                .help("Copy \(label)")
                .accessibilityLabel("Copy \(label)")
            }
            .padding(.vertical, 2)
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

struct CountdownRing: View {
    let remaining: Int
    let period: Int
    var size: CGFloat = 26

    var body: some View {
        let fraction = Double(remaining) / Double(max(period, 1))
        let color: Color = remaining <= 5 ? .red : .accentColor
        ZStack {
            Circle().stroke(.quaternary, lineWidth: 3)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: remaining)
            Text("\(remaining)")
                .font(.system(size: size * 0.38, weight: .semibold).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
