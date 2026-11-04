/*
Purpose: Centralizes the purple palette and reusable panel styling.
MVVM: Presentation-only helpers shared by views; no model state or program rules.
Functions:
- PanelModifier.body(content:) wraps content in padding, a panel background,
  rounded corners, and a subtle border.
- View.plexusPanel() applies PanelModifier using the course's modifier/extension pattern.
PlexusTheme's named asset colors resolve to white/light or purple/dark variants
according to the current SwiftUI appearance. Asset catalogs own both palettes.
*/

import SwiftUI

enum PlexusTheme {
    static let purple = Color("BrandPurple")
    static let background = Color("AppBackground")
    static let panel = Color("PanelBackground")
    static let raised = Color("RaisedBackground")
    static let accent = Color("AccentForeground")
    static let border = Color("PanelBorder")
    static let grid = Color("CanvasGrid")
    static let warning = Color("BranchAccent")
}

struct PanelModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .background(PlexusTheme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(PlexusTheme.border))
    }
}

extension View {
    func plexusPanel() -> some View { modifier(PanelModifier()) }
}
