//
//  FluentEmoji.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct FluentEmoji: View {
    let name: String
    var size: CGFloat

    init(_ name: String, size: CGFloat = 28) {
        self.name = name
        self.size = size
    }

    var body: some View {
        Image(decorative: "Fluent/\(name)")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
