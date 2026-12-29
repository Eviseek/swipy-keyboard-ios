import CoreGraphics

nonisolated enum KeyboardMetrics {
    /// Letter keys in the widest row.
    static let columns: CGFloat = 10
    static let rowHeight: CGFloat = 54
    static let compactRowHeight: CGFloat = 40
    static let suggestionBarHeight: CGFloat = 40
    /// The emoji panel has 7 columns, like the system emoji keyboard.
    static let emojiColumns = 7
    /// A 34 pt emoji draws about 40 pt tall. Rows stay this height on every panel size,
    /// so 4 rows fit even with the suggestion bar off; a taller panel shows the next row below.
    static let emojiRowHeight: CGFloat = 40

    /// The circle behind the selected category tab.
    static let emojiTabSelection: CGFloat = 28
    static let emojiTabHeight: CGFloat = 40
    /// How far long-press tiles rise, as a share of the key height.
    static let selectedTileLift: CGFloat = 0.5
    static let tileLift: CGFloat = 0.2
    /// How long the lift and color take to move to a newly selected tile.
    /// Short, so the strip keeps up with a sliding finger.
    static let tileSelectionSeconds = 0.15
    /// Popups kept on screen while they fade.
    static let trailLength = 4
    static let trailFadeSeconds = 0.35
    /// How long a popup takes to glide back into its key once the finger lifts. Slower than the rise,
    /// so the return reads as settling. The accent fades over the same time, so the color is gone as it lands.
    static let popupReturnSeconds = 0.25
    /// The language name on the space bar is faint at rest, so it doesn't compete with the letters.
    static let languageNameRestOpacity = 0.25
    /// How long the name takes to fade back after a language switch.
    static let languageNameFadeSeconds = 0.4
    /// The middle row lights up quickly when a swipe begins, then fades slowly: about a second in total.
    static let rowHighlightRiseSeconds = 0.15
    static let rowHighlightFadeSeconds = 0.85
}
