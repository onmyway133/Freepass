//
//  VaultImporter.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated enum VaultImporter {
    enum Failure: LocalizedError {
        case unreadable
        case unknownFormat
        case encrypted
        case empty

        var errorDescription: String? {
            switch self {
            case .unreadable: "The file couldn't be read. It may be damaged or not fully downloaded."
            case .unknownFormat: "Freepass doesn't know this file. Use a .1pux, .json, .zip, or .csv export with a header row."
            case .encrypted: "This export is encrypted. Export again and pick the .json format without encryption."
            case .empty: "There are no items in this file."
            }
        }
    }

    static func read(_ data: Data) throws -> ImportBatch {
        let batch = try parse(data)
        guard !batch.items.isEmpty else { throw Failure.empty }
        return batch
    }

    private static func parse(_ data: Data) throws -> ImportBatch {
        if ZipArchive.isZip(data) {
            let archive = try ZipArchive(data)
            if let export = try archive.contents(of: "export.data") {
                return try OnePasswordImport.read(export)
            }
            if let export = try archive.contents(of: "data.json") {
                var batch = try BitwardenImport.read(export)
                batch.skippedAttachments = archive.names.count { $0 != "data.json" && !$0.hasSuffix("/") }
                return batch
            }
            if let path = UplockImport.dataPath(in: archive.names), let export = try archive.contents(of: path) {
                return try UplockImport.read(export)
            }
            throw Failure.unknownFormat
        }
        if let object = try? JSONSerialization.jsonObject(with: data) {
            if let list = object as? [Any], !list.isEmpty { return try UplockImport.read(data) }
            let json = JSONValue(object)
            return json["accounts"].array.isEmpty
                ? try BitwardenImport.read(data)
                : try OnePasswordImport.read(data)
        }
        guard let text = String(data: data, encoding: .utf8) else { throw Failure.unknownFormat }
        return try CSVImport.read(text)
    }
}

nonisolated struct JSONValue {
    private let raw: Any?

    init(_ raw: Any?) {
        self.raw = raw
    }

    init(data: Data) throws {
        guard let object = try? JSONSerialization.jsonObject(with: data) else {
            throw VaultImporter.Failure.unreadable
        }
        raw = object
    }

    subscript(key: String) -> JSONValue {
        JSONValue((raw as? [String: Any])?[key])
    }

    var array: [JSONValue] { (raw as? [Any])?.map(JSONValue.init) ?? [] }
    var object: [String: JSONValue]? { (raw as? [String: Any])?.mapValues(JSONValue.init) }
    var number: Double? { (raw as? NSNumber)?.doubleValue }
    var bool: Bool { (raw as? NSNumber)?.boolValue ?? false }
    var string: String { raw as? String ?? (raw as? NSNumber)?.stringValue ?? "" }
}
