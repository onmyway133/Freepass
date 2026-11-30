//
//  FormButtonStyle.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

extension View {
    func formButton() -> some View {
        buttonStyle(.glass)
            .buttonBorderShape(.capsule)
            .controlSize(.small)
    }
}
