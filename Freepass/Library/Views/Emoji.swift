//
//  Emoji.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

nonisolated enum Emoji: String, CaseIterable, Codable, Identifiable, Sendable {
    case key
    case oldKey
    case locked
    case lockedWithKey
    case unlocked
    case creditCard
    case memo
    case idCard
    case antenna
    case laptop
    case robot
    case bank
    case passport
    case ticket
    case desktop
    case floppy
    case cardFileBox
    case star
    case hourglass
    case alarmClock
    case warning
    case calendar
    case spiralCalendar
    case bell
    case folder
    case label
    case house
    case briefcase
    case family
    case redHeart
    case rocket
    case gem
    case seedling
    case videoGame
    case graduationCap
    case airplane
    case palmTree
    case fire
    case shield
    case moneyBag
    case globe
    case sparkles
    case magnifier
    case partyPopper
    case package
    case puzzle

    var id: Self { self }

    static let vaultChoices: [Emoji] = [
        .house, .briefcase, .family, .redHeart, .rocket, .gem, .seedling, .videoGame,
        .graduationCap, .airplane, .palmTree, .fire, .shield, .moneyBag, .globe, .sparkles,
        .lockedWithKey, .package, .puzzle, .partyPopper,
    ]
}

struct EmojiView: View {
    let emoji: Emoji
    var size: CGFloat = 20

    init(_ emoji: Emoji, size: CGFloat = 20) {
        self.emoji = emoji
        self.size = size
    }

    var body: some View {
        Image(emoji.rawValue)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

#Preview {
    LazyVGrid(columns: Array(repeating: GridItem(.fixed(44)), count: 8)) {
        ForEach(Emoji.allCases) { EmojiView($0, size: 36) }
    }
    .padding()
}
