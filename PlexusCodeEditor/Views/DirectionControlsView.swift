/*
Purpose: Arranges program inputs like WASD, with Up above Left, Down, and Right.
MVVM: Borrows the editor and passes input intent through DirectionButtonView.
body reserves consistent positions so missing controls never shift other arrows.
*/
import SwiftUI

struct DirectionControlsView: View {
    let viewModel: EditorViewModel

    var body: some View {
        VStack(spacing: 4) {
            DirectionButtonView(direction: .up, viewModel: viewModel)
            HStack(spacing: 4) {
                DirectionButtonView(direction: .left, viewModel: viewModel)
                DirectionButtonView(direction: .down, viewModel: viewModel)
                DirectionButtonView(direction: .right, viewModel: viewModel)
            }
        }
    }
}
