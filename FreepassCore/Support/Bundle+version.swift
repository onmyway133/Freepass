//
//  Bundle+version.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

extension Bundle {
    var versionString: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
