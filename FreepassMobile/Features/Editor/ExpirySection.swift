//
//  ExpirySection.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ExpirySection: View {
    @Binding var expiresAt: Date?

    var body: some View {
        Section {
            Toggle("Expires", isOn: Binding(
                get: { expiresAt != nil },
                set: { expiresAt = $0 ? Calendar.current.date(byAdding: .day, value: 90, to: .now) : nil }
            ))
            if let date = expiresAt {
                DatePicker(
                    "Expiry Date", selection: Binding(get: { date }, set: { expiresAt = $0 }),
                    displayedComponents: .date
                )
            }
        } footer: {
            Text("Freepass can remind you before it expires.")
        }
    }
}
