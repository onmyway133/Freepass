//
//  OptionButton.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct OptionButton<Value: Hashable>: View {
    struct Option: Identifiable {
        let value: Value
        let title: String
        var emoji: String?
        var color: Color?

        var id: Value { value }
    }

    let label: String
    let options: [Option]
    @Binding var selection: Value
    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented = true
        } label: {
            HStack(spacing: 6) {
                if let current { OptionMark(emoji: current.emoji, color: current.color, size: 18) }
                Text(current?.title ?? "None")
                    .lineLimit(1)
                Image(systemSymbol: .chevronUpChevronDown)
                    .font(.caption2.bold())
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.capsule)
        .accessibilityLabel("\(label): \(current?.title ?? "None")")
        .popover(isPresented: $isPresented) {
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(options) { option in
                        OptionRow(
                            title: option.title, emoji: option.emoji, color: option.color,
                            isSelected: option.value == selection
                        ) {
                            selection = option.value
                            isPresented = false
                        }
                    }
                }
                .padding(10)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(minWidth: 250, maxHeight: 420)
            .presentationCompactAdaptation(.popover)
        }
    }

    private var current: Option? {
        options.first { $0.value == selection }
    }
}
