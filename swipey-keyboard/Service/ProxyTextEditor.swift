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
        for edit in edits {
            switch edit {
            case .moveCursor(let offset):
                proxy.adjustTextPosition(byCharacterOffset: offset)
            case .deleteBackward(let count):
                for _ in 0..<count { proxy.deleteBackward() }
            case .insert(let text):
                proxy.insertText(text)
            }
        }
    }

    func context() -> TextContext {
        let proxy = controller?.textDocumentProxy
        return TextContext(
            before: proxy?.documentContextBeforeInput ?? "",
            after: proxy?.documentContextAfterInput ?? ""
        )
    }
}
