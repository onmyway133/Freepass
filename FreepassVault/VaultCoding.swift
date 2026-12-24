//
//  VaultCoding.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated enum VaultCoding {
    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        return decoder
    }

    static func decodeAll<Record: Decodable>(_ type: Record.Type, from data: [Data]) -> (records: [Record], unreadable: Int) {
        let records = data.compactMap { try? decoder.decode(type, from: $0) }
        return (records, data.count - records.count)
    }
}
