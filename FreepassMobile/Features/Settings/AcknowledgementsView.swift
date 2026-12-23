//
//  AcknowledgementsView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct AcknowledgementsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                InfoRow(emoji: "artist_palette", color: .orange, title: "Fluent Emoji", detail: "By Microsoft, MIT License")
                Text(license)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                InfoRow(emoji: "sparkles", color: .blue, title: "SFSafeSymbols", detail: "MIT License, github.com/SFSafeSymbols/SFSafeSymbols")
            }
            .frame(maxWidth: 720, alignment: .leading)
            .padding(20)
        }
        .navigationTitle("Acknowledgements")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var license: String {
        Bundle.main.url(forResource: "FluentEmoji-LICENSE", withExtension: "txt")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
    }
}
