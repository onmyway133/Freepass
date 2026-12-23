//
//  StrengthMeter.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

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
