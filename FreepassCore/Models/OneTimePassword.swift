//
//  OneTimePassword.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import CryptoKit
import Foundation

nonisolated struct OneTimePassword: Equatable, Sendable {
    enum Algorithm: String, Sendable, CaseIterable {
        case sha1 = "SHA1"
        case sha256 = "SHA256"
        case sha512 = "SHA512"
    }

    var secret: Data
    var issuer: String?
    var account: String?
    var algorithm: Algorithm = .sha1
    var digits: Int = 6
    var period: Int = 30

    init?(_ string: String) {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("otpauth://") {
            self.init(url: trimmed)
        } else {
            guard let secret = Base32.decode(trimmed), !secret.isEmpty else { return nil }
            self.init(secret: secret)
        }
    }

    init(secret: Data, issuer: String? = nil, account: String? = nil,
         algorithm: Algorithm = .sha1, digits: Int = 6, period: Int = 30) {
        self.secret = secret
        self.issuer = issuer
        self.account = account
        self.algorithm = algorithm
        self.digits = digits
        self.period = period
    }

    private init?(url string: String) {
        guard let components = URLComponents(string: string),
              components.host?.lowercased() == "totp" else { return nil }
        var query: [String: String] = [:]
        for item in components.queryItems ?? [] {
            query[item.name.lowercased()] = item.value
        }
        guard let rawSecret = query["secret"], let secret = Base32.decode(rawSecret), !secret.isEmpty else {
            return nil
        }
        self.secret = secret

        let label = components.path.hasPrefix("/") ? String(components.path.dropFirst()) : components.path
        if let colon = label.firstIndex(of: ":") {
            issuer = String(label[..<colon]).trimmingCharacters(in: .whitespaces)
            account = String(label[label.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
        } else if !label.isEmpty {
            account = label
        }
        if let value = query["issuer"], !value.isEmpty { issuer = value }

        if let value = query["algorithm"] {
            guard let algorithm = Algorithm(rawValue: value.uppercased()) else { return nil }
            self.algorithm = algorithm
        }
        if let value = query["digits"] {
            guard let digits = Int(value), (6...8).contains(digits) else { return nil }
            self.digits = digits
        }
        if let value = query["period"] {
            guard let period = Int(value), (1...300).contains(period) else { return nil }
            self.period = period
        }
    }

    func code(at date: Date = .now) -> String {
        let counter = UInt64(max(0, date.timeIntervalSince1970) / Double(period))
        var bigEndian = counter.bigEndian
        let message = Data(bytes: &bigEndian, count: MemoryLayout<UInt64>.size)
        let key = SymmetricKey(data: secret)

        let mac: [UInt8] = switch algorithm {
        case .sha1: Array(HMAC<Insecure.SHA1>.authenticationCode(for: message, using: key))
        case .sha256: Array(HMAC<SHA256>.authenticationCode(for: message, using: key))
        case .sha512: Array(HMAC<SHA512>.authenticationCode(for: message, using: key))
        }

        let offset = Int(mac[mac.count - 1] & 0x0f)
        let binary = (UInt32(mac[offset] & 0x7f) << 24)
            | (UInt32(mac[offset + 1]) << 16)
            | (UInt32(mac[offset + 2]) << 8)
            | UInt32(mac[offset + 3])
        var modulus: UInt32 = 1
        for _ in 0..<digits { modulus *= 10 }
        let value = binary % modulus
        let text = String(value)
        return String(repeating: "0", count: max(0, digits - text.count)) + text
    }

    func secondsRemaining(at date: Date = .now) -> Int {
        let elapsed = Int(max(0, date.timeIntervalSince1970)) % period
        return period - elapsed
    }

    static func formatted(_ code: String) -> String {
        guard code.count >= 6 else { return code }
        let middle = code.index(code.startIndex, offsetBy: code.count / 2)
        return "\(code[..<middle]) \(code[middle...])"
    }
}

nonisolated enum Base32 {
    private static let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")

    static func decode(_ string: String) -> Data? {
        var lookup: [Character: UInt8] = [:]
        for (index, character) in alphabet.enumerated() { lookup[character] = UInt8(index) }

        var bytes: [UInt8] = []
        var buffer: UInt32 = 0
        var bits = 0
        for character in string.uppercased() where !" -=\t\n".contains(character) {
            guard let value = lookup[character] else { return nil }
            buffer = (buffer << 5) | UInt32(value)
            bits += 5
            if bits >= 8 {
                bits -= 8
                bytes.append(UInt8((buffer >> UInt32(bits)) & 0xff))
            }
        }
        return Data(bytes)
    }

    static func encode(_ data: Data) -> String {
        var output = ""
        var buffer: UInt32 = 0
        var bits = 0
        for byte in data {
            buffer = (buffer << 8) | UInt32(byte)
            bits += 8
            while bits >= 5 {
                bits -= 5
                output.append(alphabet[Int((buffer >> UInt32(bits)) & 0x1f)])
            }
        }
        if bits > 0 {
            output.append(alphabet[Int((buffer << UInt32(5 - bits)) & 0x1f)])
        }
        return output
    }
}

nonisolated extension VaultItem {
    var oneTimePassword: OneTimePassword? {
        let raw = self[.oneTimeCode]
        return raw.isEmpty ? nil : OneTimePassword(raw)
    }
}
