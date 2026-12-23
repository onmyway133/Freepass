//
//  PrivacyShield.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI
import UIKit

final class PrivacyShield {
    private var window: UIWindow?

    func show() {
        guard window == nil,
              let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert + 1
        window.rootViewController = UIHostingController(rootView: ShieldView())
        window.isHidden = false
        self.window = window
    }

    func hide() {
        window?.isHidden = true
        window = nil
    }
}

private struct ShieldView: View {
    var body: some View {
        FluentEmoji("locked_with_key", size: 120)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemBackground))
            .ignoresSafeArea()
    }
}
