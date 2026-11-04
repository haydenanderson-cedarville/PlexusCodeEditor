/*
Purpose: Owns appearance, grid visibility, and execution-interval preferences.
MVVM: HomeView owns this observable view model; SettingsView binds controls to it,
and EditorViewModel/FlowCanvasView consume the same preferences.
Functions:
- init(defaults:) reads saved preferences and supplies valid defaults.
Observers:
- showsGrid, stepDuration, and appearance observers persist changes to UserDefaults.
- colorScheme maps the appearance model to SwiftUI, or nil to follow the system.
UserDefaults is the small persistence addition needed to retain settings across launches.
*/

import SwiftUI

@MainActor
@Observable
class SettingsViewModel {
    var showsGrid: Bool {
        didSet { defaults.set(showsGrid, forKey: "plexus.showsGrid") }
    }
    var stepDuration: Double {
        didSet { defaults.set(stepDuration, forKey: "plexus.stepDuration") }
    }
    var appearance: AppAppearance {
        didSet { defaults.set(appearance.rawValue, forKey: "plexus.appearance") }
    }
    var colorScheme: ColorScheme? {
        switch appearance {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        appearance = AppAppearance(rawValue: defaults.string(forKey: "plexus.appearance") ?? "system") ?? .system
        showsGrid = defaults.object(forKey: "plexus.showsGrid") as? Bool ?? true
        let saved = defaults.double(forKey: "plexus.stepDuration")
        stepDuration = PlexusProject.stepDurationRange.contains(saved) ? saved : PlexusProject.defaultStepDuration
    }
}
