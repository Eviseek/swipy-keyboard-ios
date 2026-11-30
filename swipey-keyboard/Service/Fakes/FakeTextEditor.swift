#if DEBUG
import KeyboardCore

final class FakeTextEditor: TextEditing {
    private(set) var appliedEdits: [TextEdit] = []
    var currentContext = TextContext()
    var currentTraits = FieldTraits()

    func apply(_ edits: [TextEdit]) {
        appliedEdits += edits
        currentContext = currentContext.applying(edits)
    }

    func context() -> TextContext { currentContext }
    func traits() -> FieldTraits { currentTraits }
}
#endif
