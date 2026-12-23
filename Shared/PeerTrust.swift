//
//  PeerTrust.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Darwin
import Foundation
import Security

nonisolated enum PeerTrust {
    static func isTrusted(_ fd: Int32, identifier: String) -> Bool {
        var token = audit_token_t()
        var size = socklen_t(MemoryLayout<audit_token_t>.size)
        guard getsockopt(fd, SOL_LOCAL, LOCAL_PEERTOKEN, &token, &size) == 0,
              size == socklen_t(MemoryLayout<audit_token_t>.size) else { return false }
        let data = withUnsafeBytes(of: &token) { Data($0) }

        var code: SecCode?
        let attributes = [kSecGuestAttributeAudit: data] as CFDictionary
        guard SecCodeCopyGuestWithAttributes(nil, attributes, [], &code) == errSecSuccess, let code else {
            return false
        }
        let text = """
            anchor apple generic and identifier "\(identifier)" \
            and certificate leaf[subject.OU] = "\(AgentProtocol.teamID)"
            """
        var requirement: SecRequirement?
        guard SecRequirementCreateWithString(text as CFString, [], &requirement) == errSecSuccess,
              let requirement else { return false }
        return SecCodeCheckValidity(code, [], requirement) == errSecSuccess
    }
}
