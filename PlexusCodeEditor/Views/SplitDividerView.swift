/*
Purpose: Marks the draggable boundary with a subtle handle and a 24-point touch area.
MVVM: Pure presentation; ProjectExecutionView owns the split state and drag gesture.
body draws a short capsule centered over the panel background.
*/
import SwiftUI

struct SplitDividerView: View {
    var body: some View {
        Capsule()
            .fill(PlexusTheme.border)
            .frame(width: 32, height: 4)
            .frame(maxWidth: .infinity)
            .frame(height: 24)
            .background(PlexusTheme.background)
            .contentShape(Rectangle())
    }
}
