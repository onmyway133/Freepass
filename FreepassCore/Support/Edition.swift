//
//  Edition.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

nonisolated enum Edition {
    #if STANDALONE
    static let supportsAgents = true
    #else
    static let supportsAgents = false
    #endif
}
