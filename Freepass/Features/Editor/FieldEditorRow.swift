//
//  FieldEditorRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct FieldEditorRow: View {
    let spec: VaultItem.Field.Spec
    @Binding var value: String
    @State private var isRevealed = false
    @State private var showsGenerator = false

    var body: some View {
        switch spec.style {
        case .multiline:
            TextField(spec.label, text: $value, axis: .vertical)
                .lineLimit(2...5)
        case .password, .pin, .cardNumber, .oneTimeCode:
            secretRow
        case .text, .url, .email, .envVariable:
            TextField(spec.label, text: $value, prompt: prompt)
                .autocorrectionDisabled()
        }
    }

    private var prompt: Text? {
        switch spec.style {
        case .url: Text("example.com")
        case .email: Text("name@example.com")
        case .envVariable: Text("OPENAI_API_KEY")
        default: nil
        }
    }

    private var secretRow: some View {
        LabeledContent(spec.label) {
            HStack(spacing: 6) {
                Group {
                    if isRevealed {
                        TextField(spec.label, text: $value)
                            .font(.body.monospaced())
                    } else {
                        SecureField(spec.label, text: $value)
                    }
                }
                .labelsHidden()
                .autocorrectionDisabled()

                Button {
                    isRevealed.toggle()
                } label: {
                    Image(systemSymbol: isRevealed ? .eyeSlash : .eye)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.small)
                .help(isRevealed ? "Hide" : "Reveal")
                .accessibilityLabel(isRevealed ? "Hide \(spec.label)" : "Reveal \(spec.label)")

                if spec.key == .password || spec.key == .pin {
                    Button {
                        showsGenerator = true
                    } label: {
                        Image(systemSymbol: .wandAndSparkles)
                    }
                    .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.small)
                    .help("Generate")
                    .accessibilityLabel("Generate \(spec.label)")
                    .popover(isPresented: $showsGenerator, arrowEdge: .trailing) {
                        GeneratorView(initialStyle: spec.key == .pin ? .pin : .random) { generated in
                            value = generated
                            isRevealed = true
                            showsGenerator = false
                        }
                    }
                }
            }
        }
    }
}
