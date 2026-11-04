/*
Purpose: Groups the four input entry blocks in WASD orientation in the bottom library.
MVVM: Passes the borrowed editor to each library item; the view only arranges controls.
body places Up above Left, Down, and Right. No separate functions.
*/
import SwiftUI

struct DirectionBlockLibraryView: View {
    let viewModel: EditorViewModel

    var body: some View {
        VStack(spacing: 4) {
            DirectionLibraryItemView(direction: .up, viewModel: viewModel)
            HStack(spacing: 4) {
                DirectionLibraryItemView(direction: .left, viewModel: viewModel)
                DirectionLibraryItemView(direction: .down, viewModel: viewModel)
                DirectionLibraryItemView(direction: .right, viewModel: viewModel)
            }
        }
    }
}
