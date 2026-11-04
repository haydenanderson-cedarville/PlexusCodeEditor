/*
Purpose: Provides appearance, grid visibility, and execution timing controls.
MVVM: @Bindable borrows SettingsViewModel so controls write through to the shared
preferences; the view model's observers persist changes.
Computed property:
- body builds a Toggle bound to showsGrid and a Stepper bound to stepDuration,
  with its allowed range, plus local-storage information.
Appearance buttons assign the shared view model's saved preference.
There are no explicit functions.
*/

import SwiftUI

struct SettingsView: View {
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        Form {
            Section("Appearance") {
                HStack {
                    ForEach(AppAppearance.allCases) { appearance in
                        Button(appearance.title) { viewModel.appearance = appearance }
                            .buttonStyle(.bordered)
                            .tint(viewModel.appearance == appearance ? PlexusTheme.accent : .gray)
                            .accessibilityAddTraits(viewModel.appearance == appearance ? .isSelected : [])
                    }
                }
            }
            Section("Canvas") {
                Toggle("Show grid", isOn: $viewModel.showsGrid)
            }
            Section("Execution") {
                Stepper("Default step interval: \(viewModel.stepDuration.formatted(.number.precision(.fractionLength(2)))) seconds",
                        value: $viewModel.stepDuration, in: PlexusProject.stepDurationRange, step: 0.01)
                Text("New projects start with this interval. Change an existing project's interval in Project settings.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Storage") {
                Text("Projects are saved automatically on this device.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(PlexusTheme.background)
        .navigationTitle("Settings")
    }
}
