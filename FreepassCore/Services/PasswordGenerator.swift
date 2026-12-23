//
//  PasswordGenerator.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Security

nonisolated struct PasswordGenerator: Sendable {
    enum Style: String, CaseIterable, Identifiable, Sendable {
        case random
        case passphrase
        case pin

        var id: Self { self }

        var title: String {
            switch self {
            case .random: "Random"
            case .passphrase: "Passphrase"
            case .pin: "PIN"
            }
        }
    }

    var style: Style = .random
    var length = 20
    var includesDigits = true
    var includesSymbols = true
    var wordCount = 6

    static let lowercase = Array("abcdefghijkmnopqrstuvwxyz")
    static let uppercase = Array("ABCDEFGHJKLMNPQRSTUVWXYZ")
    static let digits = Array("23456789")
    static let symbols = Array("-_.!@#$%^&*+=?")

    func generate() -> String {
        switch style {
        case .random: randomPassword()
        case .passphrase: passphrase()
        case .pin: (0..<max(length, 4)).map { _ in String(Self.randomInt(below: 10)) }.joined()
        }
    }

    private func randomPassword() -> String {
        var sets = [Self.lowercase, Self.uppercase]
        if includesDigits { sets.append(Self.digits) }
        if includesSymbols { sets.append(Self.symbols) }
        let all = sets.flatMap { $0 }
        let count = max(length, sets.count)

        var characters = sets.map { $0[Self.randomInt(below: $0.count)] }
        while characters.count < count {
            characters.append(all[Self.randomInt(below: all.count)])
        }
        for index in stride(from: characters.count - 1, to: 0, by: -1) {
            characters.swapAt(index, Self.randomInt(below: index + 1))
        }
        return String(characters)
    }

    private func passphrase() -> String {
        let words = Wordlist.words
        var parts = (0..<max(wordCount, 3)).map { _ in words[Self.randomInt(below: words.count)] }
        if includesDigits {
            let index = Self.randomInt(below: parts.count)
            parts[index] += String(Self.randomInt(below: 10))
        }
        return parts.joined(separator: "-")
    }

    static func randomInt(below upperBound: Int) -> Int {
        precondition(upperBound > 0)
        let bound = UInt32(upperBound)
        let limit = UInt32.max - (UInt32.max % bound)
        while true {
            var value: UInt32 = 0
            let status = withUnsafeMutableBytes(of: &value) {
                SecRandomCopyBytes(kSecRandomDefault, $0.count, $0.baseAddress!)
            }
            precondition(status == errSecSuccess, "Secure random source failed")
            if value < limit { return Int(value % bound) }
        }
    }

    enum Strength: Int, Comparable, Sendable {
        case weak, fair, good, strong

        static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

        var title: String {
            switch self {
            case .weak: "Weak"
            case .fair: "Fair"
            case .good: "Good"
            case .strong: "Strong"
            }
        }
    }

    static func entropyBits(of password: String) -> Double {
        guard !password.isEmpty else { return 0 }
        var pool = 0
        if password.contains(where: \.isLowercase) { pool += 26 }
        if password.contains(where: \.isUppercase) { pool += 26 }
        if password.contains(where: \.isNumber) { pool += 10 }
        if password.contains(where: { !$0.isLetter && !$0.isNumber }) { pool += 33 }
        let unique = Set(password).count
        let effectiveLength = Double(min(password.count, unique * 2))
        return effectiveLength * log2(Double(max(pool, 1)))
    }

    static func strength(of password: String) -> Strength {
        switch entropyBits(of: password) {
        case ..<40: .weak
        case ..<60: .fair
        case ..<80: .good
        default: .strong
        }
    }
}
