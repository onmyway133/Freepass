//
//  ZipArchive.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct ZipArchive {
    private struct Entry {
        let method: Int
        let compressedSize: Int
        let size: Int
        let headerOffset: Int
    }

    private let data: Data
    private var entries: [String: Entry] = [:]
    private static let maximumSize = 512 * 1024 * 1024

    var names: [String] { Array(entries.keys) }

    static func isZip(_ data: Data) -> Bool {
        data.starts(with: [0x50, 0x4b, 0x03, 0x04])
    }

    init(_ data: Data) throws {
        self.data = data
        let searchStart = max(0, data.count - 65_557)
        guard let end = data.range(
            of: Data([0x50, 0x4b, 0x05, 0x06]), options: .backwards,
            in: data.startIndex + searchStart..<data.endIndex
        ) else { throw VaultImporter.Failure.unreadable }

        let endOffset = end.lowerBound - data.startIndex
        let count = try integer(at: endOffset + 10, bytes: 2)
        var offset = try integer(at: endOffset + 16, bytes: 4)
        for _ in 0..<count {
            guard try integer(at: offset, bytes: 4) == 0x0201_4b50 else { throw VaultImporter.Failure.unreadable }
            let nameLength = try integer(at: offset + 28, bytes: 2)
            let name = String(decoding: try bytes(at: offset + 46, count: nameLength), as: UTF8.self)
            entries[name] = Entry(
                method: try integer(at: offset + 10, bytes: 2),
                compressedSize: try integer(at: offset + 20, bytes: 4),
                size: try integer(at: offset + 24, bytes: 4),
                headerOffset: try integer(at: offset + 42, bytes: 4)
            )
            offset += try 46 + nameLength
                + integer(at: offset + 30, bytes: 2)
                + integer(at: offset + 32, bytes: 2)
        }
    }

    func contents(of name: String) throws -> Data? {
        guard let entry = entries[name] else { return nil }
        guard entry.size <= Self.maximumSize else { throw VaultImporter.Failure.unreadable }
        let start = try entry.headerOffset + 30
            + integer(at: entry.headerOffset + 26, bytes: 2)
            + integer(at: entry.headerOffset + 28, bytes: 2)
        let packed = try bytes(at: start, count: entry.compressedSize)
        switch entry.method {
        case 0:
            return packed
        case 8:
            guard let unpacked = try? (packed as NSData).decompressed(using: .zlib) as Data,
                  unpacked.count == entry.size else { throw VaultImporter.Failure.unreadable }
            return unpacked
        default:
            throw VaultImporter.Failure.unreadable
        }
    }

    private func bytes(at offset: Int, count: Int) throws -> Data {
        guard offset >= 0, count >= 0, offset + count <= data.count else { throw VaultImporter.Failure.unreadable }
        return data.subdata(in: data.startIndex + offset..<data.startIndex + offset + count)
    }

    private func integer(at offset: Int, bytes count: Int) throws -> Int {
        try bytes(at: offset, count: count).reversed().reduce(0) { $0 << 8 | Int($1) }
    }
}
