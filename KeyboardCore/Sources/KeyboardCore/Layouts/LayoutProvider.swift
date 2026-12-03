import Foundation

public nonisolated enum LayoutProvider {
    public static func layout(
        language: Language,
        czechVariant: CzechLayoutVariant,
        layer: LayoutLayer,
        shifted: Bool,
        commaKey: Bool,
        includesGlobe: Bool
    ) -> KeyboardLayout {
        var rows: [[KeySpec]]
        switch layer {
        case .letters:
            rows = letterRows(language: language, czechVariant: czechVariant, shifted: shifted)
        case .numbers:
            rows = characterRows(LayoutData.numbers, thirdRowSwitch: .symbols)
        case .symbols:
            rows = characterRows(LayoutData.symbols, thirdRowSwitch: .numbers)
        }
        rows.append(bottomRow(layer: layer, commaKey: commaKey, includesGlobe: includesGlobe))
        return KeyboardLayout(rows: rows)
    }

    private static func letterRows(
        language: Language,
        czechVariant: CzechLayoutVariant,
        shifted: Bool
    ) -> [[KeySpec]] {
        let isQwertz = language == .czech && czechVariant == .qwertz
        let variants = language == .czech ? LayoutData.czechVariants : [:]
        var rows = (isQwertz ? LayoutData.qwertz : LayoutData.qwerty).map { row in
            row.map { character in
                letterKey(String(character), variants: variants, shifted: shifted, locale: language.locale)
            }
        }
        rows[2] = [KeySpec(role: .shift)] + rows[2] + [KeySpec(role: .delete)]
        return rows
    }

    private static func letterKey(
        _ letter: String,
        variants: [String: [String]],
        shifted: Bool,
        locale: Locale
    ) -> KeySpec {
        let shape = { (text: String) in shifted ? text.uppercased(with: locale) : text }
        return KeySpec(role: .letter(shape(letter)), variants: (variants[letter] ?? []).map(shape))
    }

    private static func characterRows(_ data: [String], thirdRowSwitch: LayoutLayer) -> [[KeySpec]] {
        let rows = data.map { row in row.map { KeySpec(role: .letter(String($0))) } }
        let punctuation = [KeySpec(role: .period), KeySpec(role: .comma)]
            + LayoutData.punctuation.map { KeySpec(role: .letter(String($0))) }
        let thirdRow = [KeySpec(role: .layerSwitch(to: thirdRowSwitch))] + punctuation + [KeySpec(role: .delete)]
        return rows + [thirdRow]
    }

    private static func bottomRow(layer: LayoutLayer, commaKey: Bool, includesGlobe: Bool) -> [KeySpec] {
        let isLetters = layer == .letters
        var roles: [KeyRole] = [.layerSwitch(to: isLetters ? .numbers : .letters)]
        if includesGlobe { roles.append(.globe) }
        roles += [.emoji, .space]
        // Numbers and symbols already have period and comma in the third row.
        if isLetters {
            if commaKey { roles.append(.comma) }
            roles.append(.period)
        }
        roles.append(.returnKey)
        return roles.map { role in
            // The numbers layer already has these characters as keys of their own.
            role == .period ? KeySpec(role: role, variants: LayoutData.periodVariants) : KeySpec(role: role)
        }
    }
}
