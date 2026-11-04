/*
Purpose: Draws one available program input, leaving a blank slot for missing directions.
MVVM: Sends press and release intent to EditorViewModel; connected blocks decide effects.
The button style observes native press cancellation. Assistive actions support a short
activation or an explicit hold/release. Controls are enabled only during Run.
*/
import SwiftUI

struct DirectionButtonView: View {
    let direction: InputDirection
    let viewModel: EditorViewModel

    var body: some View {
        Group {
            if viewModel.inputDirections.contains(direction) {
                Button {
                    // Touch-down is handled by the style; assistive activation uses accessibilityAction below.
                } label: {
                    Image(systemName: viewModel.inputSymbol(for: direction))
                        .frame(width: 44, height: 44)
                        .background(PlexusTheme.raised, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(DirectionPressStyle { pressed in
                    viewModel.setInputPressed(direction, pressed: pressed)
                })
                .foregroundStyle(PlexusTheme.accent)
                .disabled(!viewModel.isRunning)
                .accessibilityLabel(direction.title)
                .accessibilityHint("Hold to run this arrow's movement blocks.")
                .accessibilityAction { viewModel.pulseInput(direction) }
                .accessibilityAction(named: "Start holding") {
                    viewModel.setInputPressed(direction, pressed: true)
                }
                .accessibilityAction(named: "Release") {
                    viewModel.setInputPressed(direction, pressed: false)
                }
                .onDisappear { viewModel.setInputPressed(direction, pressed: false) }
            } else {
                Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
            }
        }
    }
}

// Retain native button cancellation while observing both touch-down and release.
private struct DirectionPressStyle: ButtonStyle {
    let pressing: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.65 : 1)
            .onChange(of: configuration.isPressed) { _, pressed in
                pressing(pressed)
            }
    }
}
