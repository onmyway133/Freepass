//
//  SecretMasker.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct SecretMasker {
    static let replacement = Array("<concealed by Freepass>".utf8)
    static let minimumLength = 4

    private let patterns: [[[UInt8]]]
    private var pending: [UInt8] = []

    init(secrets: [String]) {
        var table = [[[UInt8]]](repeating: [], count: 256)
        for pattern in Set(secrets.flatMap(Self.variants)) {
            table[Int(pattern[0])].append(pattern)
        }
        patterns = table.map { $0.sorted { $0.count > $1.count } }
    }

    mutating func mask(_ bytes: some Sequence<UInt8>) -> [UInt8] {
        pending.append(contentsOf: bytes)
        return drain(isFinal: false)
    }

    mutating func finish() -> [UInt8] {
        drain(isFinal: true)
    }

    private mutating func drain(isFinal: Bool) -> [UInt8] {
        var output: [UInt8] = []
        output.reserveCapacity(pending.count)
        var index = 0
        scan: while index < pending.count {
            for pattern in patterns[Int(pending[index])] {
                let available = pending.count - index
                if available >= pattern.count {
                    if pending[index..<index + pattern.count].elementsEqual(pattern) {
                        output += Self.replacement
                        index += pattern.count
                        continue scan
                    }
                } else if !isFinal, pending[index...].elementsEqual(pattern[..<available]) {
                    break scan
                }
            }
            output.append(pending[index])
            index += 1
        }
        pending.removeFirst(index)
        return output
    }

    private static func variants(of secret: String) -> [[UInt8]] {
        let trimmed = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.utf8.count >= minimumLength else { return [] }
        var values = [secret, trimmed]
        values += trimmed.split(whereSeparator: \.isNewline).map(String.init).filter { $0.utf8.count >= 8 }

        for value in [secret, trimmed, trimmed + "\n"] {
            let data = Data(value.utf8)
            let encoded = data.base64EncodedString()
            let wholeGroups = String(encoded.prefix(data.count / 3 * 4))
            for base64 in [encoded, wholeGroups] where base64.count >= 8 {
                values.append(base64)
                values.append(base64.replacing("+", with: "-").replacing("/", with: "_"))
            }
            values.append(data.map { String(format: "%02x", $0) }.joined())
        }

        let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        if let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: unreserved) { values.append(encoded) }
        for options in [JSONSerialization.WritingOptions.fragmentsAllowed, [.fragmentsAllowed, .withoutEscapingSlashes]] {
            if let data = try? JSONSerialization.data(withJSONObject: trimmed, options: options) {
                values.append(String(decoding: data.dropFirst().dropLast(), as: UTF8.self))
            }
        }
        return values.map { Array($0.utf8) }
    }
}
