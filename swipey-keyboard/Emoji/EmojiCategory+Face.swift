import Foundation

extension EmojiCategory {
    var symbolName: String {
        switch self {
        case .recent: "clock"
        case .smileys: "face.smiling"
        case .people: "hand.wave"
        case .nature: "leaf"
        case .food: "fork.knife"
        case .activity: "soccerball"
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
