import SwiftUI

extension View {
    /// An alert for a failed action. The screen behind it stays as it was.
    func errorAlert(_ error: Binding<AppError?>) -> some View {
        let isPresented = Binding(
            get: { error.wrappedValue != nil },
            set: { if !$0 { error.wrappedValue = nil } }
        )
        return alert(
            Text(error.wrappedValue?.localizedDescription ?? ""),
            isPresented: isPresented,
            presenting: error.wrappedValue
        ) { _ in
            Button(role: .cancel) {} label: { Text(.commonOK) }
        } message: { error in
            if let suggestion = error.recoverySuggestion { Text(suggestion) }
        }
    }
}
