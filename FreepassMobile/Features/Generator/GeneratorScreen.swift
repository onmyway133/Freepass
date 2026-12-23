//
//  GeneratorScreen.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct GeneratorScreen: View {
    var onUse: ((String) -> Void)?
    @State private var generator: PasswordGenerator
    @State private var password = ""
    @State private var rolls = 0
    @Environment(ClipboardService.self) private var clipboard

    init(initialStyle: PasswordGenerator.Style = .random, onUse: ((String) -> Void)? = nil) {
        self.onUse = onUse
        var generator = PasswordGenerator()
        generator.style = initialStyle
        if initialStyle == .pin { generator.length = 6 }
        _generator = State(initialValue: generator)
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 16) {
                    Button(action: roll) {
                        FluentEmoji("game_die", size: 84)
                            .rotationEffect(.degrees(Double(rolls) * 360))
                            .animation(.spring(duration: 0.6, bounce: 0.35), value: rolls)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Roll a new one")
                    Text(password)
                        .font(.title3.monospaced())
                        .multilineTextAlignment(.center)
                        .textSelection(.enabled)
                        .contentTransition(.opacity)
                        .frame(maxWidth: .infinity, minHeight: 60)
                    StrengthMeter(password: password)
                    actions
                }
                .padding(.vertical, 8)
            }
            options
        }
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Generator")
        .sensoryFeedback(.impact, trigger: rolls)
        .onAppear { if password.isEmpty { password = generator.generate() } }
        .onChange(of: generator.style) { _, style in
            generator.length = style == .pin ? 6 : 20
        }
        .onChange(of: settingsKey) { password = generator.generate() }
    }

    private var actions: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                Button("Roll", action: roll)
                    .buttonStyle(.glass)
                if let onUse {
                    Button("Use It") { onUse(password) }
                        .buttonStyle(.glassProminent)
                } else {
                    Button("Copy") { clipboard.copy(password, label: generator.style.title, kind: .generatedSecret) }
                        .buttonStyle(.glassProminent)
                }
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }

    private var options: some View {
        Section {
            LabeledContent("Style") {
                OptionButton(
                    label: "Style",
                    options: PasswordGenerator.Style.allCases.map { .init(value: $0, title: $0.title, emoji: $0.emoji) },
                    selection: $generator.style
                )
            }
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

    private var settingsKey: [Int] {
        [generator.style.hashValue, generator.length, generator.wordCount,
         generator.includesDigits ? 1 : 0, generator.includesSymbols ? 1 : 0]
    }

    private func roll() {
        rolls += 1
        password = generator.generate()
    }
}

private extension PasswordGenerator.Style {
    var emoji: String {
        switch self {
        case .random: "sparkles"
        case .passphrase: "memo"
        case .pin: "mobile_phone"
        }
    }
}
