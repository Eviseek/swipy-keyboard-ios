import Foundation
import KeyboardCore
import Observation

@Observable final class KeyboardViewModel {
    private(set) var theme = Theme.defaultLight
    private(set) var settings = KeyboardSettings()
    private(set) var language = Language.english
    private(set) var layer = LayoutLayer.letters
    private(set) var shift = ShiftState.off
    /// Open for `shiftDoubleTapWindow` after a shift tap; a second tap while it runs locks shift.
    private var shiftDoubleTapTask: Task<Void, Never>?
    private let thresholds = TouchThresholds()
    /// What the suggestion bar shows.
    private(set) var bar = SuggestionBarContent.completions([])
    /// True when the system doesn't draw its own globe key below the keyboard.
    var includesGlobe = false

    /// True for a moment after a language switch, so the space bar shows the new name at full strength.
    private(set) var showsLanguageName = false
    private var languageNameTask: Task<Void, Never>?
    /// How long the language name stays at full strength after a switch.
    static let languageNameDuration: Duration = .seconds(1)

    /// True while the middle row lights up after a swipe began; the view then fades it back.
    private(set) var highlightsMiddleRow = false
    private var rowHighlightTask: Task<Void, Never>?

    private(set) var showsEmoji = false
    /// What the emoji panel shows. It only catches up with `latestRecentEmoji` when the panel closes.
    private(set) var recentEmoji: [String] = []
    /// Every emoji used so far, including this panel visit. Kept in memory too,
    /// because without Full Access saving fails and the list only lasts while the keyboard is open.
    private(set) var latestRecentEmoji = RecentEmoji()
    /// Shown while a key is long-pressed.
    var longPressStrip: LongPressStrip?
    /// The character key under the newest finger right now.
    private(set) var pressMark: PressMark?
    private var pressCount = 0
    /// Popups gliding back into their key after the finger moved on. Their keys stay hidden until they land.
    private(set) var returningMarks: [PressMark] = []
    /// A little longer than the popup's glide back down: SwiftUI starts the glide on the next frame,
    /// so the key returns only once the popup has surely landed on it. Until then the popup's own letter covers the spot.
    static let popupReturnDuration: Duration = .seconds(KeyboardMetrics.popupReturnSeconds) + .milliseconds(50)
    /// The keys without a popup (shift, delete, space, …) that a finger is on right now, filled with the accent color.
    private(set) var pressedKeys: [PlacedKey] = []

    var cycler = SuggestionCycler()
    /// The text as the last suggestion swipe left it.
    var cycleContext: TextContext?

    let editor: TextEditing
    let candidateProvider: CandidateProvider
    private let userDictionary: UserDictionaryStorage
    private let themeStorage: ThemeStorage
    private let settingsStorage: SettingsStorage
    let stateStorage: KeyboardStateStorage
    private let onNextKeyboard: () -> Void
    private let clock: any Clock<Duration>
    /// The text right after the keyboard added a space, to recognise `3. 1`.
    private var autoSpaceContext: TextContext?
    /// The text as the last typed or deleted character left it. Only there is a word "being typed".
    private var typingContext: TextContext?

    init(
        editor: TextEditing,
        candidateProvider: CandidateProvider,
        userDictionary: UserDictionaryStorage,
        themeStorage: ThemeStorage,
        settingsStorage: SettingsStorage,
        stateStorage: KeyboardStateStorage,
        onNextKeyboard: @escaping () -> Void,
        clock: any Clock<Duration> = ContinuousClock()
    ) {
        self.clock = clock
        self.editor = editor
        self.candidateProvider = candidateProvider
        self.userDictionary = userDictionary
        self.themeStorage = themeStorage
        self.settingsStorage = settingsStorage
        self.stateStorage = stateStorage
        self.onNextKeyboard = onNextKeyboard
    }

    var layout: KeyboardLayout {
        LayoutProvider.layout(
            language: language,
            variant: settings.layoutVariant(for: language),
            layer: layer,
            shifted: shift.isShifted,
            commaKey: settings.commaKey,
            includesGlobe: includesGlobe
        )
    }

    /// Runs each time the keyboard appears, so changes made in the app are picked up.
    func onAppear(isDark: Bool) {
        settings = settingsStorage.load()
        let state = stateStorage.load()
        language = state.activeLanguage
        latestRecentEmoji = RecentEmoji(emoji: state.recentEmoji, useOrder: state.recentEmojiUseOrder)
        recentEmoji = latestRecentEmoji.emoji
        showsEmoji = false
        layer = .letters
        longPressStrip = nil
        pressMark = nil
        returningMarks = []
        pressedKeys = []
        languageNameTask?.cancel()
        showsLanguageName = false
        clearRowHighlight()
        cycler.reset()
        typingContext = nil
        // Caps lock lasts while the keyboard is open, like the system keyboard's.
        closeShiftDoubleTapWindow()
        shift = .off
        candidateProvider.reload()
        refresh(for: editor.context())
        onAppearanceChanged(isDark: isDark)
    }

    func onAppearanceChanged(isDark: Bool) {
        theme = themeStorage.load().theme(isDark: isDark)
    }

    /// A finger went down. Only character keys pop up; the newest finger's key is the one marked,
    /// and a key without a mark clears the previous finger's, which fires the moment this one lands.
    func onPress(_ key: PlacedKey?) {
        startReturn(of: pressMark)
        guard let key, Self.popsUp(key.spec), let text = key.spec.typedText else {
            pressMark = nil
            return
        }
        pressCount += 1
        pressMark = PressMark(id: pressCount, text: text, frame: key.frame)
    }

    /// A long press opened a strip, which takes the popup's place. The popup is dropped, not returned,
    /// so the key comes back as soon as the strip closes instead of waiting for a glide nobody sees.
    func showLongPressStrip(_ strip: LongPressStrip?) {
        longPressStrip = strip
        if strip != nil { pressMark = nil }
    }

    /// The popup glides back down; its key reappears only once it has landed.
    private func startReturn(of mark: PressMark?) {
        guard let mark else { return }
        returningMarks.append(mark)
        Task { [weak self, clock] in
            try? await clock.sleep(for: Self.popupReturnDuration)
            self?.returningMarks.removeAll { $0.id == mark.id }
        }
    }

    /// A finger landed, lifted, or made another key fire early. Keys that pop up are left out:
    /// the popup is their accent, and a fill fading on the key after it returns would blink.
    func onPressedKeysChanged(_ keys: [PlacedKey]) {
        let filled = keys.filter { !Self.popsUp($0.spec) }
        guard filled != pressedKeys else { return }
        pressedKeys = filled
    }

    /// Character keys pop up when pressed; every other key fills in place instead.
    private static func popsUp(_ spec: KeySpec) -> Bool {
        spec.typedText != nil && spec.role != .space && spec.role != .returnKey
    }

    /// The finger lifted, or the system took the touch away.
    func onRelease() {
        startReturn(of: pressMark)
        pressMark = nil
        longPressStrip = nil
    }

    /// The host's text or cursor changed.
    func onTextChanged() {
        refresh(for: editor.context())
    }

    func onTap(_ key: KeySpec) {
        switch key.role {
        case .letter, .comma, .period, .space, .returnKey:
            type(key)
        case .delete:
            performTyping([.deleteBackward(count: 1)])
        case .shift:
            onShiftTapped()
        case .layerSwitch(let target):
            layer = target
            // The panel is closing, so emoji added during this visit can show up now.
            if showsEmoji { recentEmoji = latestRecentEmoji.emoji }
            showsEmoji = false
        case .globe:
            onNextKeyboard()
        case .emoji:
            showsEmoji = true
            clearRowHighlight()
        }
    }

    /// Here rather than in the emoji extension, so `remember` and both recent lists can stay private.
    func onEmoji(_ emoji: String) {
        cycler.reset()
        performTyping([.insert(emoji)])
        remember(emoji)
    }

    /// Saves at once, so nothing is lost if the keyboard goes away with the panel open,
    /// but leaves `recentEmoji` alone: the open panel's list must not move under the finger.
    private func remember(_ emoji: String) {
        latestRecentEmoji.use(emoji)
        var state = stateStorage.load()
        state.recentEmoji = latestRecentEmoji.emoji
        state.recentEmojiUseOrder = latestRecentEmoji.useOrder
        // Without Full Access the list only lasts until the keyboard closes.
        try? stateStorage.save(state)
    }

    /// Applies edits and re-evaluates the capital for the text they lead to.
    func perform(_ edits: [TextEdit]) {
        guard !edits.isEmpty else { return }
        // Shift, a letter, shift is two single taps, not a double tap.
        closeShiftDoubleTapWindow()
        let result = editor.context().applying(edits)
        editor.apply(edits)
        refresh(for: result)
    }

    func addToDictionary(_ word: String) {
        // Without Full Access nothing can be saved.
        try? userDictionary.add(word, language: language)
        candidateProvider.reload()
    }

    func switchLanguage() {
        language = language.next
        var state = stateStorage.load()
        state.activeLanguage = language
        // Without Full Access nothing can be saved; the language then lasts until the keyboard closes.
        try? stateStorage.save(state)
        refresh(for: editor.context())
        showLanguageName()
    }

    /// Shows the name at full strength, then lets it fade. A new switch restarts the wait.
    private func showLanguageName() {
        languageNameTask?.cancel()
        showsLanguageName = true
        languageNameTask = Task { [weak self, clock] in
            try? await clock.sleep(for: Self.languageNameDuration)
            guard !Task.isCancelled else { return }
            self?.showsLanguageName = false
        }
    }

    /// Hints that the middle row is the natural place to swipe. A new swipe restarts it.
    func highlightMiddleRow() {
        rowHighlightTask?.cancel()
        highlightsMiddleRow = true
        rowHighlightTask = Task { [weak self, clock] in
            try? await clock.sleep(for: .seconds(KeyboardMetrics.rowHighlightRiseSeconds))
            guard !Task.isCancelled else { return }
            self?.highlightsMiddleRow = false
        }
    }

    /// The keys are going away, so the highlight must not be there when they return.
    private func clearRowHighlight() {
        rowHighlightTask?.cancel()
        highlightsMiddleRow = false
    }

    private func type(_ key: KeySpec) {
        guard let text = key.typedText else { return }
        type(text)
    }

    /// Types text the way the keys do, so smart punctuation applies to it too.
    func type(_ text: String) {
        let context = editor.context()
        let typed = context.applying(.insert(text))
        let extra = SmartPunctuation.edits(
            afterTyping: text,
            in: typed,
            settings: settings,
            traits: editor.traits(),
            afterAutoSpace: context == autoSpaceContext
        )
        let result = typed.applying(extra)
        // Only a space that follows a typed mark counts, not the one from a double-space period.
        let addedAutoSpace = extra.last == .insert(" ") || extra.last == .insert(text + " ")
        autoSpaceContext = addedAutoSpace ? result : nil
        performTyping([.insert(text)] + extra)
    }

    func performTyping(_ edits: [TextEdit]) {
        typingContext = editor.context().applying(edits)
        perform(edits)
    }

    /// Everything on screen that depends on the text around the cursor.
    /// Caps lock is kept: only the shift key ends it.
    private func refresh(for context: TextContext) {
        if shift != .locked {
            shift = SmartPunctuation.shouldShift(for: context, traits: editor.traits()) ? .on : .off
        }
        bar = barContent(for: context)
    }

    /// Already on or locked, and not the second tap of a double tap, which still has to lock it.
    var keepsShiftWhenHeld: Bool { shift.isShifted && shiftDoubleTapTask == nil }

    /// One tap toggles shift, a second tap soon after locks it, and a tap while locked turns it off.
    private func onShiftTapped() {
        if shiftDoubleTapTask != nil {
            closeShiftDoubleTapWindow()
            setShift(.locked)
            return
        }
        switch shift {
        case .off:
            setShift(.on)
            openShiftDoubleTapWindow()
        case .on:
            setShift(.off)
            // Off then on again quickly is still a double tap on the system keyboard.
            openShiftDoubleTapWindow()
        case .locked:
            setShift(.off)
        }
    }

    private func openShiftDoubleTapWindow() {
        shiftDoubleTapTask = Task { [weak self, clock, thresholds] in
            try? await clock.sleep(for: thresholds.shiftDoubleTapWindow)
            guard !Task.isCancelled else { return }
            self?.shiftDoubleTapTask = nil
        }
    }

    private func closeShiftDoubleTapWindow() {
        shiftDoubleTapTask?.cancel()
        shiftDoubleTapTask = nil
    }

    /// A shift change outside `refresh` (the shift key). Predictions are cased by shift, so the bar is rebuilt
    /// for the same text, and the shift the user chose is kept.
    private func setShift(_ state: ShiftState) {
        shift = state
        bar = barContent(for: editor.context())
    }

    /// With the bar hidden nothing is looked up. Otherwise: a running cycle, completions of the
    /// word being typed, predictions after a space, or nothing.
    func barContent(for context: TextContext) -> SuggestionBarContent {
        guard settings.suggestionBarVisible else { return .completions([]) }
        if !cycler.words.isEmpty, cycleContext?.isSamePlace(as: context) == true {
            return .cycling(words: cycler.words, position: cycler.position)
        }
        if typingContext?.isSamePlace(as: context) == true, let word = TypingWord.current(in: context) {
            let previous = PreviousWord.find(in: context, beforeOffset: -word.count)
            let words = candidateProvider.completions(for: word, after: previous, language: language)
            return .completions(Array(words.prefix(SuggestionBarView.slotCount)))
        }
        guard settings.nextWordPredictions, context.before.last.map(\.isWhitespace) ?? true else {
            return .completions([])
        }
        let previous = PreviousWord.find(in: context, beforeOffset: 0)
        let words = candidateProvider.predictions(after: previous, language: language)
        return .predictions(words.prefix(SuggestionBarView.slotCount).map(casedForShift))
    }

    private func casedForShift(_ word: String) -> String {
        switch shift {
        case .off: word
        case .on: word.capitalizedFirst
        case .locked: word.uppercased(with: language.locale)
        }
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
