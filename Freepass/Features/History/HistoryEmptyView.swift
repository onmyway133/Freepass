//
//  HistoryEmptyView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct HistoryEmptyView: View {
    var body: some View {
        VStack(spacing: 14) {
            IconBadge(symbol: .clockArrowTriangleheadCounterclockwiseRotate90, color: .teal, size: 56)
            VStack(spacing: 4) {
                Text("No earlier versions")
                    .font(.title3.bold())
                Text("When you change this item, the version before it is kept here.")
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
