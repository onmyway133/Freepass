//
//  FormButtonStyle.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

extension View {
    func formButton(iconOnly: Bool = false) -> some View {
        buttonStyle(.glass)
            .buttonBorderShape(iconOnly ? .circle : .capsule)
            .controlSize(.small)
    }

    func formIconButton() -> some View {
        formButton(iconOnly: true)
    }
}
