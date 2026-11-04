import SwiftUI

struct InspectorView: View {
    @Bindable var viewModel: EditorViewModel

    private func binding(for parameter: BlockParameter) -> Binding<String> {
        Binding(get: { viewModel.argument(parameter) },
                set: { viewModel.setArgument(parameter, value: $0) })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let block = viewModel.selectedBlock {
                    Label(block.title, systemImage: block.kind.symbol)
                        .font(.headline).foregroundStyle(viewModel.color(for: block.kind))
                    Text(block.kind.detail).font(.caption).foregroundStyle(.secondary)
                    if block.kind.hasValue {
                        LabeledContent(block.kind.valueLabel) {
                            TextField(block.kind.valueLabel, text: $viewModel.selectedValue)
                                .textFieldStyle(.roundedBorder)
                                .accessibilityLabel(block.kind.valueLabel)
                        }
                    }
                    ForEach(block.kind.parameters) { parameter in
                        LabeledContent(parameter.label) {
                            if parameter.choices.isEmpty {
                                TextField(parameter.label, text: binding(for: parameter))
                                    .textFieldStyle(.roundedBorder)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .accessibilityLabel(parameter.label)
                            } else {
                                Picker(parameter.label, selection: binding(for: parameter)) {
                                    ForEach(parameter.choices, id: \.self) { choice in
                                        Text(choice).tag(choice)
                                    }
                                }
                                .labelsHidden()
                                .accessibilityLabel(parameter.label)
                            }
                        }
                    }
                    if block.kind == .condition || block.kind == .ifVariable {
                        Picker("Comparison", selection: $viewModel.selectedComparison) {
                            ForEach(ComparisonOperator.allCases) { comparison in
                                Text(comparison.rawValue).tag(comparison)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    BlockHelpView(kind: block.kind)
                    Button("Disconnect outputs", systemImage: "link.badge.plus") { viewModel.disconnectSelected() }
                    Button("Delete block", systemImage: "trash", role: .destructive) { viewModel.deleteSelected() }
                } else {
                    Text("Select any block to edit its values or connections.").foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(4)
            .disabled(viewModel.isRunning)
        }
    }
}

private struct BlockHelpView: View {
    let kind: BlockKind

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if kind == .repeatLoop {
                Text("Connect Body to your sequence, then connect its last block back to Repeat. Done runs after 0...100 repetitions. Nested repeats work the same way.")
            }
            if kind == .moveHorizontalWhileHeld || kind == .moveVerticalWhileHeld {
                Text("Connect after an arrow event. During Run, hold that arrow to move; release to stop. Speed is tiles/second on a map and points/second otherwise (−1000...1000).")
            }
            if kind == .defineMap {
                Text("Width and height are 2...64 tiles. Coordinates start at (0, 0), top-left. Defining a map clears entities and returns the player to the origin. Scrolling maps can be panned; Follow player controls the camera.")
            }
            if kind == .spawnEnemy || kind == .spawnGoal || kind == .spawnWall {
                Text("Define a map first. Entity names use letters, numbers, and underscores. Reusing a name replaces that entity. X/Y use tile coordinates. Walls extend right and down from their origin.")
            }
            if kind == .spawnEnemy || kind == .setEntityVelocity {
                Text("Enemy speeds use tiles/second (−20...20). Moving enemies bounce at walls and map edges. A speed of 0 stops that axis.")
            }
            if kind == .spawnEnemy || kind == .spawnGoal {
                Text("Initial variables: health=3,damage=1. Contact can win, lose, or do nothing. Use None with If touching and Win/Lose blocks for custom rules.")
            }
            if kind == .setVariable || kind == .addVariable || kind == .ifVariable || kind == .randomNumber {
                Text("Owner is global, player, or a spawned entity's name. Set defines a variable; Add and If require it to exist. Random stores a whole number within inclusive limits.")
            }
            if kind == .ifTouching {
                Text("Target is player or an entity name. Touching accepts player, enemy, goal, wall, or a specific entity name. Use contact None to handle outcomes here.")
            }
            if kind == .wait {
                Text("Run pauses this path for 0...60 seconds. Held movement and enemies continue during the wait. Step advances manually.")
            }
            if kind == .setPosition || kind == .moveEntity {
                Text("Target is player or an entity name. X/Y are absolute coordinates for Set position and signed distances for Move entity. Map coordinates use tiles; positive Y points down. Walls block movement.")
            }
            Text("Number fields accept references: $score, $counter, $player.health, or $enemy1.health. Define variables before reading them.")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}
