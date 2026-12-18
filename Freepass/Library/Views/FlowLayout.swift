//
//  FlowLayout.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8
    var fillsRows = false
    var centersRows = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let lines = lines(for: subviews, width: width)
        let height = lines.map(\.height).reduce(0, +) + lineSpacing * CGFloat(max(lines.count - 1, 0))
        let usedWidth = lines.map(\.width).max() ?? 0
        return CGSize(width: (fillsRows || centersRows) && width.isFinite ? width : usedWidth, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for line in lines(for: subviews, width: bounds.width) {
            let extra = fillsRows ? (bounds.width - line.width) / CGFloat(line.indices.count) : 0
            var x = centersRows && !fillsRows ? bounds.minX + (bounds.width - line.width) / 2 : bounds.minX
            for index in line.indices {
                let natural = subviews[index].sizeThatFits(.unspecified)
                let fits = natural.width <= bounds.width
                let width = Self.size(of: subviews[index], within: bounds.width).width + extra
                let proposal = fits && extra == 0
                    ? ProposedViewSize.unspecified
                    : ProposedViewSize(width: width, height: line.height)
                let dy = centersRows ? (line.height - subviews[index].sizeThatFits(proposal).height) / 2 : 0
                subviews[index].place(at: CGPoint(x: x, y: y + dy), proposal: proposal)
                x += width + spacing
            }
            y += line.height + lineSpacing
        }
    }

    private struct Line {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private static func size(of subview: LayoutSubview, within width: CGFloat) -> CGSize {
        let natural = subview.sizeThatFits(.unspecified)
        guard natural.width > width else { return natural }
        return subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
    }

    private func lines(for subviews: Subviews, width: CGFloat) -> [Line] {
        var lines: [Line] = []
        var current = Line()
        for index in subviews.indices {
            let size = Self.size(of: subviews[index], within: width)
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > width, !current.indices.isEmpty {
                lines.append(current)
                current = Line()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { lines.append(current) }
        return lines
    }
}
