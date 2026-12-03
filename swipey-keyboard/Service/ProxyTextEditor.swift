import KeyboardCore
import UIKit

/// The only code that touches `textDocumentProxy`.
final class ProxyTextEditor: TextEditing {
    private weak var controller: UIInputViewController?

    init(controller: UIInputViewController) {
        self.controller = controller
    }

    func apply(_ edits: [TextEdit]) {
        guard let proxy = controller?.textDocumentProxy else { return }
        // The host may report changes late, so the context is tracked here while editing.
        var current = context()
        for edit in edits {
            apply(edit, to: proxy, in: current)
            current = current.applying(edit)
        }
    }

    func context() -> TextContext {
        let proxy = controller?.textDocumentProxy
        return TextContext(
            before: proxy?.documentContextBeforeInput ?? "",
            after: proxy?.documentContextAfterInput ?? ""
        )
    }

    func traits() -> FieldTraits {
        let proxy = controller?.textDocumentProxy
        return FieldTraits(
            keyboardType: Self.keyboardType(proxy?.keyboardType ?? .default),
            autocapitalization: Self.autocapitalization(proxy?.autocapitalizationType ?? .sentences)
        )
    }

    private func apply(_ edit: TextEdit, to proxy: UITextDocumentProxy, in context: TextContext) {
        switch edit {
        case .moveCursor(let offset):
            proxy.adjustTextPosition(byCharacterOffset: Self.utf16Offset(offset, in: context))
        case .deleteBackward(let count):
            for _ in 0..<count { proxy.deleteBackward() }
        case .insert(let text):
            proxy.insertText(text)
        }
    }
}

private extension ProxyTextEditor {
    /// `TextEdit` counts characters, but the host moves the cursor in UTF-16 units.
    static func utf16Offset(_ offset: Int, in context: TextContext) -> Int {
        offset > 0
            ? context.after.prefix(offset).utf16.count
            : -context.before.suffix(-offset).utf16.count
    }

    static func keyboardType(_ type: UIKeyboardType) -> FieldTraits.KeyboardType {
        switch type {
        case .URL, .webSearch: .url
        case .emailAddress: .email
        default: .other
        }
    }

    static func autocapitalization(_ type: UITextAutocapitalizationType) -> FieldTraits.Autocapitalization {
        switch type {
        case .none: .none
        case .words: .words
        case .allCharacters: .allCharacters
        default: .sentences
        }
    }
}
