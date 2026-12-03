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

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(strip.tiles.enumerated()), id: \.offset) { index, tile in
                tileView(tile, distance: abs(index - strip.selected))
            }
        }
        // Tiles that come within reach of the selection fade in instead of popping.
        .animation(fade, value: strip.selected)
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
                // The color always fades; it's not movement, so Reduce Motion keeps it.
                .animation(fade, value: strip.selected)
                .offset(x: tile.frame.minX, y: top(of: tile, distance: distance))
                // The lift glides between tiles, or snaps with Reduce Motion on.
                .animation(reduceMotion ? nil : glide, value: strip.selected)
                .transition(.opacity)
        }
    }

    private var fade: Animation { .easeOut(duration: KeyboardMetrics.tileSelectionSeconds) }
    private var glide: Animation { .snappy(duration: KeyboardMetrics.tileSelectionSeconds) }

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
