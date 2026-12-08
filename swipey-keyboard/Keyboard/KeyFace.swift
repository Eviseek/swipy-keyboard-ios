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
        case .shift: self = .symbol(Self.shiftSymbol(for: shift))
        case .delete: self = .symbol("delete.left")
        case .returnKey: self = .symbol("return")
        case .emoji: self = .symbol("face.smiling")
        case .globe: self = .symbol("globe")
        case .layerSwitch(let layer): self = .title(Self.title(of: layer))
        }
    }

    /// Caps lock gets the system keyboard's own symbol, so it reads differently from a one-letter shift.
    private static func shiftSymbol(for shift: ShiftState) -> String {
        switch shift {
        case .off: "shift"
        case .on: "shift.fill"
        case .locked: "capslock.fill"
        }
    }

    /// Only shift has a state VoiceOver needs to hear.
    static func accessibilityValue(for role: KeyRole, shift: ShiftState) -> LocalizedStringResource? {
        guard role == .shift else { return nil }
        switch shift {
        case .off: return .keyboardShiftOff
        case .on: return .keyboardShiftOn
        case .locked: return .keyboardShiftLocked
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
