//
//  CountdownRing.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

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
