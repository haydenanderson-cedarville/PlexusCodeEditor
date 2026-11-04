import SwiftUI

struct GameStateView: View {
    let viewModel: EditorViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Game") {
                    LabeledContent("Outcome", value: viewModel.program.outcome.title)
                    LabeledContent("Player X", value: viewModel.program.characterX.formatted())
                    LabeledContent("Player Y", value: viewModel.program.characterY.formatted())
                    LabeledContent("Counter", value: viewModel.program.counter.formatted())
                    if let error = viewModel.program.runtimeError { Text(error).foregroundStyle(.red) }
                }
                VariableRowsView(title: "Global variables", values: viewModel.program.variables)
                VariableRowsView(title: "Player variables", values: viewModel.program.playerVariables)
                ForEach(viewModel.program.entities) { entity in
                    Section("\(entity.id) · \(entity.kind.rawValue)") {
                        LabeledContent("Position", value: "\(entity.x.formatted()), \(entity.y.formatted())")
                        LabeledContent("Contact", value: entity.contact.rawValue)
                        VariableValuesView(values: entity.variables)
                    }
                }
            }
            .navigationTitle("Game state")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

private struct VariableRowsView: View {
    let title: String
    let values: [String: Double]

    var body: some View {
        Section(title) { VariableValuesView(values: values) }
    }
}

private struct VariableValuesView: View {
    let values: [String: Double]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var names: [String] { values.keys.sorted() }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if names.isEmpty { Text("No variables").foregroundStyle(.secondary) }
            ForEach(names, id: \.self) { name in
                LabeledContent(name) {
                    Text(values[name, default: 0].formatted())
                        .contentTransition(.numericText())
                }
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: values)
    }
}
