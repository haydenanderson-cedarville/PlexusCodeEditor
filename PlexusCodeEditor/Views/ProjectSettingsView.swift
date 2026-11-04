import SwiftUI

struct ProjectSettingsView: View {
    @Bindable var viewModel: EditorViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Execution") {
                    Stepper(value: $viewModel.stepDuration,
                            in: PlexusProject.stepDurationRange, step: 0.01) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Step interval (seconds)")
                            TextField("Seconds", value: $viewModel.stepDuration,
                                      format: .number.precision(.fractionLength(2)))
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                                .frame(maxWidth: 110)
                                .accessibilityLabel("Step interval in seconds")
                        }
                    }
                    Text("Enter a value from 0.01 to 2.00 seconds.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("Saved with this project. Changes apply to the next step delay. Wait blocks keep their specified duration.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Project settings")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
