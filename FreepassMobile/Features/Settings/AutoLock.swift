//
//  AutoLock.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

enum AutoLock {
    private static let immediately = -1

    static let options: [OptionButton<Int>.Option] = [
        .init(value: immediately, title: "Right away"), .init(value: 1, title: "1 minute"),
        .init(value: 5, title: "5 minutes"), .init(value: 15, title: "15 minutes"),
        .init(value: 60, title: "1 hour"), .init(value: 0, title: "Never"),
    ]

    static func binding(_ settings: Settings) -> Binding<Int> {
        Binding {
            settings.locksOnHide ? immediately : settings.autoLockMinutes
        } set: { value in
            settings.locksOnHide = value == immediately
            if value != immediately { settings.autoLockMinutes = value }
        }
    }
}
