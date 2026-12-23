//
//  SheetHero.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct SheetHero: View {
    let symbol: SFSymbol
    var color: Color = .blue
    let title: String
    let detail: String

    var body: some View {
        Section {
            HStack(spacing: 12) {
                IconBadge(symbol: symbol, color: color, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
