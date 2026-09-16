//
//  GeneratorView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct GeneratorView: View {
    let onUse: (String) -> Void
    @State private var generator: PasswordGenerator
    @State private var password = ""
    @Environment(ClipboardService.self) private var clipboard

    init(initialStyle: PasswordGenerator.Style = .random, onUse: @escaping (String) -> Void) {
        self.onUse = onUse
        var generator = PasswordGenerator()
        generator.style = initialStyle
        if initialStyle == .pin { generator.length = 6 }
        _generator = State(initialValue: generator)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            preview
            StrengthMeter(password: password)
            options
            actions
        }
        .padding(18)
        .frame(width: 340)
        .onAppear(perform: regenerate)
        .onChange(of: generator.style) { _, style in
            generator.length = style == .pin ? 6 : 20
            regenerate()
        }
        .onChange(of: generator.length) { regenerate() }
        .onChange(of: generator.wordCount) { regenerate() }
        .onChange(of: generator.includesDigits) { regenerate() }
        .onChange(of: generator.includesSymbols) { regenerate() }
    }

    private var preview: some View {
        HStack {
            Text(password)
                .font(.title3.monospaced())
                .textSelection(.enabled)
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: regenerate) {
                Image(systemSymbol: .arrowClockwise)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .help("Regenerate")
            .accessibilityLabel("Regenerate")
        }
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Style", selection: $generator.style) {
                ForEach(PasswordGenerator.Style.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            switch generator.style {
            case .random:
                Stepper("Length: \(generator.length)", value: $generator.length, in: 8...64)
                Toggle("Numbers", isOn: $generator.includesDigits)
                Toggle("Symbols", isOn: $generator.includesSymbols)
            case .passphrase:
                Stepper("Words: \(generator.wordCount)", value: $generator.wordCount, in: 3...10)
                Toggle("Add a number", isOn: $generator.includesDigits)
            case .pin:
                Stepper("Digits: \(generator.length)", value: $generator.length, in: 4...12)
            }
        }
    }

    private var actions: some View {
        HStack {
            Button("Copy") {
                clipboard.copy(password, label: "Password", kind: .generatedSecret)
            }
            .buttonStyle(.glass)
            Spacer()
            Button("Use Password") { onUse(password) }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
        }
        .buttonBorderShape(.capsule)
    }

    private func regenerate() {
        password = generator.generate()
    }
}

struct StrengthMeter: View {
    let password: String

    var body: some View {
        let strength = PasswordGenerator.strength(of: password)
        HStack(spacing: 8) {
            HStack(spacing: 3) {
                ForEach(0..<4) { index in
                    Capsule()
                        .fill(index <= strength.rawValue ? color(strength) : Color.secondary.opacity(0.2))
                        .frame(height: 4)
                }
            }
            Text(strength.title)
                .font(.caption.weight(.medium))
                .foregroundStyle(color(strength))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Strength: \(strength.title)")
    }

    private func color(_ strength: PasswordGenerator.Strength) -> Color {
        switch strength {
        case .weak: .red
        case .fair: .orange
        case .good: .yellow
        case .strong: .green
        }
    }
}
