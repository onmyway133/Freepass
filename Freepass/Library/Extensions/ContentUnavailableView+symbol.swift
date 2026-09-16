//
//  ContentUnavailableView+symbol.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView {
    init(_ title: String, systemSymbol: SFSymbol, description: Text? = nil) {
        self.init {
            SwiftUI.Label(title, systemSymbol: systemSymbol)
        } description: {
            description
        }
    }
}
