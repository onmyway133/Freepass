//
//  KindList.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct KindList: View {
    @Binding var selection: VaultItem.Kind

    var body: some View {
        List(selection: optionalSelection) {
            ForEach(VaultItem.Kind.allCases) { kind in
                Label {
                    Text(kind.title)
                } icon: {
                    IconBadge(symbol: kind.symbol, color: kind.color, size: 24)
                }
                .padding(.vertical, 3)
                .tag(kind)
            }
        }
        .listStyle(.sidebar)
        .frame(width: 210)
    }

    private var optionalSelection: Binding<VaultItem.Kind?> {
        Binding(
            get: { selection },
            set: { newValue in
                guard let newValue else { return }
                withAnimation(.snappy(duration: 0.2)) { selection = newValue }
            }
        )
    }
}
