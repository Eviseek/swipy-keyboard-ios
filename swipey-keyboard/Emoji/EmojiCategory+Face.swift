import Foundation

extension EmojiCategory {
    var symbolName: String {
        switch self {
        case .recent: "clock"
        case .smileys: "face.smiling"
        case .people: "hand.wave"
        case .nature: "leaf"
        // Every symbol needs a `.fill` variant: the selected tab shows filled.
        case .food: "carrot"
        case .activity: "basketball"
        case .travel: "car"
        case .objects: "lightbulb"
        case .symbols: "heart"
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .recent: .emojiCategoryRecent
        case .smileys: .emojiCategorySmileys
        case .people: .emojiCategoryPeople
        case .nature: .emojiCategoryNature
        case .food: .emojiCategoryFood
        case .activity: .emojiCategoryActivity
        case .travel: .emojiCategoryTravel
        case .objects: .emojiCategoryObjects
        case .symbols: .emojiCategorySymbols
        }
    }
}
