#if DEBUG
import KeyboardCore

final class FakeTextEditor: TextEditing {
    private(set) var appliedEdits: [TextEdit] = []
    var currentContext = TextContext()

    func apply(_ edits: [TextEdit]) {
        appliedEdits += edits
    }

    func context() -> TextContext { currentContext }
}
#endif
