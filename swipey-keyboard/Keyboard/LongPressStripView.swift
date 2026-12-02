import KeyboardCore
import SwiftUI

/// The selected tile is raised in the accent color, its neighbors sit lower in a darker
/// shade, and farther tiles are plain text.
struct LongPressStripView: View {
    let strip: LongPressStrip
    let theme: Theme
    /// How far the strip may reach above the keys, and the user's own adjustment.
    let headroom: CGFloat
    let verticalOffset: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(strip.tiles.enumerated()), id: \.offset) { index, tile in
                tileView(tile, distance: abs(index - strip.selected))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder private func tileView(_ tile: LongPressStrip.Tile, distance: Int) -> some View {
        // Without variants the normal keys stay visible, so far tiles aren't drawn twice.
        if distance <= 1 || strip.hidesKeys {
            Text(verbatim: tile.text)
                .textStyle(.keyCharacter)
                .foregroundStyle(Color(theme.foreground))
                .frame(width: tile.frame.width, height: tile.frame.height)
                .background(fill(distance: distance), in: RoundedRectangle(cornerRadius: CornerRadius.radius8))
                .offset(x: tile.frame.minX, y: top(of: tile, distance: distance))
        }
    }

    private func fill(distance: Int) -> Color {
        switch distance {
        case 0: Color(theme.accent)
        case 1: Color(theme.accent.darkened())
        default: .clear
        }
    }

    private func top(of tile: LongPressStrip.Tile, distance: Int) -> CGFloat {
        let lift = tile.frame.height * (distance == 0 ? KeyboardMetrics.selectedTileLift : KeyboardMetrics.tileLift)
        // The keyboard can't draw above its own top edge.
        return max(tile.frame.minY - lift + verticalOffset, -headroom)
    }
}
