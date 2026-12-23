//
//  FieldEditor.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct FieldEditor: View {
    let spec: VaultItem.Field.Spec
    @Binding var value: String
    @State private var isRevealed = false
    @State private var showsGenerator = false

    var body: some View {
        switch spec.style {
        case .oneTimeCode:
            CodeSetupEditor(label: spec.label, value: $value)
        case .password, .pin, .cardNumber, .secretMultiline:
            titled { secret }
        case .date:
            dateRow
        case .choice(let options):
            LabeledContent(spec.label) {
                OptionButton(label: spec.label, options: choices(options), selection: $value)
            }
        case .multiline:
            titled { TextField(spec.label, text: $value, axis: .vertical).lineLimit(2...5).accessibilityLabel(spec.label) }
        case .text, .url, .email, .envVariable:
            titled {
                TextField(prompt, text: $value)
                    .keyboardType(keyboard)
                    .textContentType(contentType)
                    .textInputAutocapitalization(spec.style == .text && !isIdentifier ? .words : .never)
                    .autocorrectionDisabled()
                    .accessibilityLabel(spec.label)
            }
        }
    }

    private func titled(@ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(spec.label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            content()
        }
    }

    private var secret: some View {
        HStack(spacing: 8) {
            Group {
                if isRevealed {
                    TextField(spec.label, text: $value, axis: spec.style == .secretMultiline ? .vertical : .horizontal)
                        .font(.body.monospaced())
                } else {
                    SecureField(spec.label, text: $value)
                }
            }
            .accessibilityLabel(spec.label)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .keyboardType([.pin, .cardNumber].contains(spec.style) ? .numberPad : .default)
            Button(isRevealed ? "Hide \(spec.label)" : "Reveal \(spec.label)", systemImage: isRevealed ? "eye.slash" : "eye") { isRevealed.toggle() }
            if spec.key == .password || spec.key == .pin {
                Button("Generate \(spec.label)", systemImage: "wand.and.sparkles") { showsGenerator = true }
                    .sheet(isPresented: $showsGenerator) { generator }
            }
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
    }

    private var generator: some View {
        NavigationStack {
            GeneratorScreen(initialStyle: spec.key == .pin ? .pin : .random) { generated in
                value = generated
                isRevealed = true
                showsGenerator = false
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { showsGenerator = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var dateRow: some View {
        let formatter = VaultItem.fieldDateFormatter()
        return LabeledContent(spec.label) {
            if let date = formatter.date(from: value) {
                HStack {
                    DatePicker(
                        spec.label,
                        selection: Binding(get: { date }, set: { value = formatter.string(from: $0) }),
                        displayedComponents: .date
                    )
                    .labelsHidden()
                    Button("Clear \(spec.label)", systemImage: "xmark") { value = "" }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.glass)
                        .buttonBorderShape(.circle)
                }
            } else {
                Button("Add Date") { value = formatter.string(from: .now) }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
            }
        }
    }

    private func choices(_ options: [String]) -> [OptionButton<String>.Option] {
        let extra = value.isEmpty || options.contains(value) ? [] : [value]
        return [.init(value: "", title: "None")] + (options + extra).map { .init(value: $0, title: $0) }
    }

    private var isIdentifier: Bool {
        [.username, .memberID, .orderNumber, .routingNumber, .swift, .hostname, .port, .networkName, .softwareVersion].contains(spec.key)
    }

    private var prompt: String {
        switch spec.style {
        case .url: "example.com"
        case .email: "name@example.com"
        case .envVariable: "API_KEY"
        default: spec.label
        }
    }

    private var keyboard: UIKeyboardType {
        switch spec.style {
        case .url: .URL
        case .email: .emailAddress
        case .envVariable: .asciiCapable
        default:
            switch spec.key {
            case .cardExpiry, .port: .numbersAndPunctuation
            case .phone: .phonePad
            default: .default
            }
        }
    }

    private var contentType: UITextContentType? {
        switch spec.key {
        case .email: .emailAddress
        case .phone: .telephoneNumber
        case .fullName: .name
        default: nil
        }
    }
}
