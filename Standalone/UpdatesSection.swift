//
//  UpdatesSection.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct UpdatesSection: View {
    @State private var checksAutomatically = UpdaterService.shared.automaticallyChecksForUpdates.wrappedValue

    var body: some View {
        Section {
            Toggle("Check for updates automatically", isOn: $checksAutomatically)
                .onChange(of: checksAutomatically) { _, isOn in
                    UpdaterService.shared.automaticallyChecksForUpdates.wrappedValue = isOn
                }
            LabeledContent("New version") {
                Button("Check Now") { UpdaterService.shared.checkForUpdates() }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
            }
        } header: {
            Text("Updates")
        } footer: {
            Text("Update checks ask GitHub for the latest version. They never include anything from your vault.")
        }
    }
}
