/*
Purpose: Shows output and fitted flow with a resizable split, or full-screen output.
MVVM: Borrows EditorViewModel; local state owns presentation only, preserving runtime.
body lays out fixed panes and offers a full-screen toggle that preserves the split.
outputHeight(in:translation:) clamps the drag to keep both panes visible.
DragGesture updates transient translation, then commits a fraction when released.
The adjustable accessibility action changes that same fraction without a drag.
*/
import SwiftUI

struct ProjectExecutionView: View {
    let viewModel: EditorViewModel
    let inspect: (CodeBlock) -> Void
    @State private var isProgramFullScreen = false
    @State private var outputFraction: CGFloat = 1.0 / 3.0
    @GestureState private var dragTranslation: CGFloat = 0

    private func outputHeight(in available: CGFloat, translation: CGFloat = 0) -> CGFloat {
        // Leave room for output text, a two-dimensional stage, and held-input controls.
        let minimum = min(360, available * 0.6)
        let maximum = available - min(100, available * 0.2)
        return min(maximum, max(minimum, available * outputFraction + translation))
    }

    var body: some View {
        GeometryReader { geometry in
            let available = max(1, geometry.size.height - 24)
            let output = outputHeight(in: available, translation: dragTranslation)
            VStack(spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    ProgramPreviewView(viewModel: viewModel)
                        .padding(.top, 40)
                    Button(isProgramFullScreen ? "Show flow chart" : "Full screen",
                           systemImage: isProgramFullScreen
                           ? "arrow.down.right.and.arrow.up.left"
                           : "arrow.up.left.and.arrow.down.right") {
                        isProgramFullScreen.toggle()
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .padding(6)
                }
                .background(PlexusTheme.panel)
                .frame(height: isProgramFullScreen ? geometry.size.height : output)
                if !isProgramFullScreen {
                    SplitDividerView()
                        .gesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .named("executionSplit"))
                                .updating($dragTranslation) { value, state, _ in
                                    state = value.translation.height
                                }
                                .onEnded { value in
                                    outputFraction = outputHeight(in: available,
                                        translation: value.translation.height) / available
                                }
                        )
                        .accessibilityLabel("Program output size")
                        .accessibilityValue("\(Int(output / available * 100)) percent")
                        .accessibilityAdjustableAction { direction in
                            switch direction {
                            case .increment:
                                outputFraction = outputHeight(in: available, translation: available * 0.05) / available
                            case .decrement:
                                outputFraction = outputHeight(in: available, translation: -available * 0.05) / available
                            @unknown default: break
                            }
                        }
                    FittedFlowView(viewModel: viewModel, inspect: inspect)
                        .frame(height: available - output)
                }
            }
            .coordinateSpace(name: "executionSplit")
        }
        .toolbar(isProgramFullScreen ? .hidden : .visible, for: .navigationBar)
    }
}

#Preview {
    ProjectExecutionView(viewModel: EditorViewModel(), inspect: { _ in })
}
