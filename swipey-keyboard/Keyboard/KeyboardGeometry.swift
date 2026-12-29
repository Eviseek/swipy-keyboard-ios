import CoreGraphics
import KeyboardCore

/// Turns a layout and a size into key frames, used both for drawing and for hit testing.
nonisolated struct KeyboardGeometry: Sendable, Equatable {
    let rows: [[PlacedKey]]
    let width: CGFloat

    var keys: [PlacedKey] { rows.flatMap(\.self) }

    /// The second row's band across the full width, including the space beside a short row.
    var middleRowFrame: CGRect {
        guard rows.count > 1, let key = rows[1].first else { return .zero }
        return CGRect(x: 0, y: key.frame.minY, width: width, height: key.frame.height)
    }

    init(layout: KeyboardLayout, size: CGSize) {
        width = size.width
        let rowHeight = size.height / CGFloat(max(layout.rows.count, 1))
        rows = layout.rows.enumerated().map { index, row in
            Self.place(row, width: size.width, y: CGFloat(index) * rowHeight, height: rowHeight)
        }
    }

    /// The key under the point. A point beside a short row picks the nearest key in that row.
    func key(at point: CGPoint) -> PlacedKey? {
        guard let first = rows.first?.first else { return nil }
        let index = Int((point.y / first.frame.height).rounded(.down))
        let row = rows[min(max(index, 0), rows.count - 1)]
        return row.min { Self.distance(from: point.x, to: $0.frame) < Self.distance(from: point.x, to: $1.frame) }
    }

    func isInBottomRow(_ key: PlacedKey) -> Bool {
        rows.last?.contains(key) == true
    }

    func isInBottomRow(_ point: CGPoint) -> Bool {
        guard let top = rows.last?.first?.frame.minY else { return false }
        return point.y >= top
    }

    private static func distance(from x: CGFloat, to frame: CGRect) -> CGFloat {
        max(frame.minX - x, x - frame.maxX, 0)
    }

    private static func place(_ row: [KeySpec], width: CGFloat, y: CGFloat, height: CGFloat) -> [PlacedKey] {
        let unit = width / KeyboardMetrics.columns
        let widths = widthUnits(of: row)
        var x = (width - widths.reduce(0, +) * unit) / 2
        return zip(row, widths).map { spec, units in
            let keyWidth = units * unit
            defer { x += keyWidth }
            return PlacedKey(spec: spec, frame: CGRect(x: x, y: y, width: keyWidth, height: height))
        }
    }

    /// Widths in letter-key units.
    private static func widthUnits(of row: [KeySpec]) -> [CGFloat] {
        let inDeleteRow = row.contains { $0.role == .delete }
        let fixed = row.map { fixedUnits($0.role, inDeleteRow: inDeleteRow) }
        let flexible = fixed.filter { $0 == nil }.count
        let remaining = max(KeyboardMetrics.columns - fixed.compactMap(\.self).reduce(0, +), 0)
        // In the delete row the middle keys fill the width. The space bar always does.
        let fill = remaining / CGFloat(max(flexible, 1))
        return fixed.map { $0 ?? fill }
    }

    /// `nil` means the key stretches over what the fixed keys leave.
    private static func fixedUnits(_ role: KeyRole, inDeleteRow: Bool) -> CGFloat? {
        switch role {
        case .space: nil
        case .shift, .delete, .layerSwitch: 1.5
        case .returnKey: 1.75
        case .letter, .period, .comma: inDeleteRow ? nil : 1
        case .emoji, .globe: 1
        }
    }
}
