import SwiftUI

/// The visible part of a key.
struct KeyFaceView: View {
    let face: KeyFace

    var body: some View {
        switch face {
        case .character(let text):
            Text(verbatim: text).textStyle(.keyCharacter)
        case .title(let text):
            Text(verbatim: text).textStyle(.keyAction).lineLimit(1)
        case .symbol(let name):
            Image(systemName: name).textStyle(.keySymbol)
        }
    }
}
