import Foundation
import KeyboardCore

/// What a key shows and what VoiceOver says for it.
enum KeyFace {
    case character(String)
    case title(String)
    case symbol(String)

    init(_ role: KeyRole, language: Language, shift: ShiftState) {
        switch role {
        case .letter(let text): self = .character(text)
        case .comma: self = .character(",")
        case .period: self = .character(".")
        case .space: self = .title("◁ \(language.displayName) ▷")
        case .shift: self = .symbol(shift == .on ? "shift.fill" : "shift")
        case .delete: self = .symbol("delete.left")
        case .returnKey: self = .symbol("return")
        case .emoji: self = .symbol("face.smiling")
        case .globe: self = .symbol("globe")
        case .layerSwitch(let layer): self = .title(Self.title(of: layer))
        }
    }

    private static func title(of layer: LayoutLayer) -> String {
        switch layer {
        case .letters: "ABC"
        case .numbers: "123"
        case .symbols: "#+="
        }
    }

    /// `nil` for characters, which VoiceOver reads as they are.
    static func accessibilityLabel(for role: KeyRole) -> LocalizedStringResource? {
        switch role {
        case .letter, .comma, .period: nil
        case .space: .keyboardKeySpace
        case .shift: .keyboardKeyShift
        case .delete: .keyboardKeyDelete
        case .returnKey: .keyboardKeyReturn
        case .emoji: .keyboardKeyEmoji
        case .globe: .keyboardKeyGlobe
        case .layerSwitch(.letters): .keyboardKeyLetters
        case .layerSwitch(.numbers): .keyboardKeyNumbers
        case .layerSwitch(.symbols): .keyboardKeySymbols
        }
    }
}
