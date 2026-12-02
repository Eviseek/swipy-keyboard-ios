import SwiftUI
import UIKit

struct OnboardingView: View {
    @State private var viewModel: OnboardingViewModel
    @Environment(\.openURL) private var openURL

    init(viewModel: OnboardingViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Form {
            stepsSection
            fullAccessSection
            testSection
        }
        .navigationTitle(Text(.onboardingTitle))
    }

    private var stepsSection: some View {
        Section {
            Text(.onboardingStepOpenSettings)
            Text(.onboardingStepEnable)
            Text(.onboardingStepSwitch)
            Button(action: openSettings) { Text(.onboardingOpenSettings) }
        } header: {
            Text(.onboardingStepsHeader)
        }
    }

    private var fullAccessSection: some View {
        Section {
            Text(.onboardingFullAccessReason)
            Text(.onboardingFullAccessPrivacy)
        } header: {
            Text(.onboardingFullAccessHeader)
        }
    }

    private var testSection: some View {
        Section {
            TextField(text: $viewModel.testText, axis: .vertical) { Text(.onboardingTestPlaceholder) }
                .lineLimit(3...6)
        } header: {
            Text(.onboardingTestHeader)
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

#Preview {
    NavigationStack { OnboardingView(viewModel: OnboardingViewModel()) }
}
