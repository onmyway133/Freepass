//
//  TintPicker.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct TintPicker: View {
    @Binding var tint: Vault.Tint?
    var automatic: Color?
    let fallback: Vault.Tint
    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            HStack(spacing: 6) {
                Circle()
                    .fill(currentColor)
                    .frame(width: 10, height: 10)
                Text(currentTitle)
                Image(systemSymbol: .chevronUpChevronDown)
                    .font(.caption2.bold())
                    .foregroundStyle(.secondary)
            }
        }
        .formButton()
        .accessibilityLabel("Color: \(currentTitle)")
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            VStack(spacing: 2) {
                if let automatic {
                    TagRow(title: "Automatic", symbol: .circleFill, color: automatic, isSelected: tint == nil) {
                        choose(nil)
                    }
                }
                ForEach(Vault.Tint.allCases) { option in
                    TagRow(title: option.title, symbol: .circleFill, color: option.color, isSelected: isSelected(option)) {
                        choose(option)
                    }
                }
            }
            .padding(10)
            .frame(width: 200)
        }
    }

    private var currentColor: Color {
        tint?.color ?? automatic ?? fallback.color
    }

    private var currentTitle: String {
        tint?.title ?? (automatic == nil ? fallback.title : "Automatic")
    }

    private func isSelected(_ option: Vault.Tint) -> Bool {
        tint == option || (tint == nil && automatic == nil && option == fallback)
    }

    private func choose(_ option: Vault.Tint?) {
        withAnimation(.snappy(duration: 0.2)) { tint = option }
        isPresented = false
    }
}
