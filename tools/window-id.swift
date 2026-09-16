//
//  window-id.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import CoreGraphics
import Foundation

let owner = CommandLine.arguments.dropFirst().first ?? "Freepass"
let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
let windows = list.filter { ($0[kCGWindowOwnerName as String] as? String) == owner && ($0[kCGWindowLayer as String] as? Int) == 0 }
let best = windows.max { a, b in
    let ra = a[kCGWindowBounds as String] as? [String: CGFloat] ?? [:]
    let rb = b[kCGWindowBounds as String] as? [String: CGFloat] ?? [:]
    return (ra["Width"] ?? 0) * (ra["Height"] ?? 0) < (rb["Width"] ?? 0) * (rb["Height"] ?? 0)
}
if let id = best?[kCGWindowNumber as String] as? Int { print(id) } else { exit(1) }
