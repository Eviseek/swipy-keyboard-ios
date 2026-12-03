import KeyboardCore
import SwiftUI
import UIKit

/// Hosts the SwiftUI keyboard. UIKit is required here: it is how iOS loads a keyboard extension.
final class KeyboardViewController: UIInputViewController {
    private lazy var viewModel = makeViewModel()
    private var heightConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()
        embed(UIHostingController(rootView: KeyboardRootView(viewModel: viewModel)))
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (controller: Self, _) in
            controller.viewModel.onAppearanceChanged(isDark: controller.isDark)
        }
        registerForTraitChanges([UITraitVerticalSizeClass.self]) { (controller: Self, _) in
            controller.updateHeight()
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.onAppear(isDark: isDark)
        updateHeight()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // iOS holds back touches near the screen edges while it checks for its own edge swipes,
        // so keys at the sides (shift, delete) got their touch late or together with the lift.
        // The window exists only once the keyboard is on screen.
        view.window?.gestureRecognizers?.forEach { $0.delaysTouchesBegan = false }
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        // Only reliable once the keyboard is on screen, so it is read during layout.
        if viewModel.includesGlobe != needsInputModeSwitchKey {
            viewModel.includesGlobe = needsInputModeSwitchKey
        }
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        viewModel.onTextChanged()
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        viewModel.onTextChanged()
    }

    private var isDark: Bool {
        traitCollection.userInterfaceStyle == .dark
    }

    private func makeViewModel() -> KeyboardViewModel {
        let storage = AppGroupFileStorage()
        return KeyboardViewModel(
            editor: ProxyTextEditor(controller: self),
            candidateProvider: WordListCandidateProvider(userDictionary: storage),
            userDictionary: storage,
            themeStorage: storage,
            settingsStorage: storage,
            stateStorage: storage,
            onNextKeyboard: { [weak self] in self?.advanceToNextInputMode() }
        )
    }

    private func embed(_ host: UIHostingController<KeyboardRootView>) {
        host.safeAreaRegions = []
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(host)
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)
    }

    private func updateHeight() {
        let isCompact = traitCollection.verticalSizeClass == .compact
        let keys = (isCompact ? KeyboardMetrics.compactRowHeight : KeyboardMetrics.rowHeight) * 4
        let bar = viewModel.settings.suggestionBarVisible ? KeyboardMetrics.suggestionBarHeight : 0
        let height = keys + bar
        if let heightConstraint {
            heightConstraint.constant = height
            return
        }
        let constraint = view.heightAnchor.constraint(equalToConstant: height)
        // Below required, so it doesn't fight the system's temporary height during presentation.
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        heightConstraint = constraint
    }
}
