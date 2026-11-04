/*
Purpose: Provides a compact draggable event block in the library.
MVVM: Button taps ask EditorViewModel to add an entry; drag data uses BlockKind.
body shows the direction symbol. Adding a block never assigns movement behavior.
*/
import SwiftUI

struct DirectionLibraryItemView: View {
    let direction: InputDirection
    let viewModel: EditorViewModel

    var body: some View {
        Button {
            viewModel.add(direction.blockKind)
        } label: {
            Image(systemName: viewModel.inputSymbol(for: direction))
                .frame(width: 44, height: 44)
                .background(PlexusTheme.raised, in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .foregroundStyle(PlexusTheme.accent)
        .draggable(direction.blockKind.rawValue)
        .disabled(viewModel.isRunning)
        .accessibilityLabel("Add " + direction.title + " input block")
    }
}
