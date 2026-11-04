/*
Purpose: Defines the user's appearance preference.
MVVM: Model value persisted by SettingsViewModel and selected by SettingsView.
Properties:
- id identifies each option; title provides its label.
No explicit functions; raw values keep the saved preference stable.
*/
import Foundation

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}
