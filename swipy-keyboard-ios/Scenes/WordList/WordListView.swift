import KeyboardCore
import SwiftUI

struct WordListView: View {
    @State private var viewModel: WordListViewModel
    @Environment(\.scenePhase) private var scenePhase

    init(viewModel: WordListViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 0) {
            languagePicker
            ContentStateView(state: viewModel.state, emptyTitle: .wordListEmptyTitle, retry: viewModel.load) {
                wordList($0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle(Text(.tabWordList))
        .searchable(text: $viewModel.query)
        .task { viewModel.load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { viewModel.load() }
        }
        .errorAlert($viewModel.error)
    }

    private var languagePicker: some View {
        Picker(selection: $viewModel.language) {
            ForEach(Language.allCases, id: \.self) { language in
                Text(verbatim: language.displayName).tag(language)
            }
        } label: {
            Text(.wordListLanguage)
        }
        .pickerStyle(.segmented)
        .padding([.horizontal, .bottom], Spacing.space16)
    }

    @ViewBuilder private func wordList(_ words: [String]) -> some View {
        if words.isEmpty {
            ContentUnavailableView.search(text: viewModel.query)
        } else {
            List(words, id: \.self) { word in
                Text(verbatim: word)
                    .swipeActions {
                        Button(role: .destructive) { viewModel.delete(word) } label: { Text(.commonDelete) }
                    }
            }
            .refreshable { viewModel.load() }
        }
    }
}

#if DEBUG
#Preview("Content") {
    NavigationStack {
        WordListView(viewModel: WordListViewModel(userDictionary: Container.preview.userDictionary))
    }
}

#Preview("Empty") {
    NavigationStack {
        WordListView(viewModel: WordListViewModel(userDictionary: FakeUserDictionaryStorage()))
    }
}
#endif
