import KeyboardCore

protocol TextEditing: AnyObject {
    func apply(_ edits: [TextEdit])
    func context() -> TextContext
    func traits() -> FieldTraits
}
