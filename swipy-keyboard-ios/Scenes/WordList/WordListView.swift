import SwiftUI

/// Placeholder until the real screen is built.
struct WordListView: View {
    var body: some View {
        ContentUnavailableView { Text(.commonComingSoon) }
            .navigationTitle(Text(.tabWordList))
    }
}

#Preview {
    NavigationStack { WordListView() }
}
