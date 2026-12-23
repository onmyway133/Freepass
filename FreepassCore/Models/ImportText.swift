//
//  ImportText.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

enum ImportText {
    static func items(_ count: Int) -> String {
        count == 1 ? "1 Item" : "\(count) Items"
    }
}
