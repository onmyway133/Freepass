//
//  GroupRequest.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

enum GroupRequest: Identifiable, Hashable {
    case newFolder
    case newTag
    case folder(Folder)
    case tag(String)

    var id: Self { self }

    var isFolder: Bool {
        switch self {
        case .newFolder, .folder: true
        case .newTag, .tag: false
        }
    }

    var isNew: Bool { self == .newFolder || self == .newTag }

    var title: String {
        switch self {
        case .newFolder: "New Folder"
        case .newTag: "New Tag"
        case .folder: "Folder"
        case .tag: "Tag"
        }
    }

    var message: String {
        switch self {
        case .newFolder, .folder: "Group items inside a vault. An item lives in one folder."
        case .newTag: "Label items across folders and vaults. An item can have many tags."
        case .tag: "Changes apply to every item with this tag."
        }
    }
}
