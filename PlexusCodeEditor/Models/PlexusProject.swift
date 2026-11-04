/*
Purpose: Represents a saved project: ID, name, blocks, step interval, and modification date.
MVVM: Model exchanged between ProjectLibraryViewModel and EditorViewModel.
Functions: No explicit functions. Swift supplies the memberwise initializer,
equality, and Codable encoding/decoding. Runtime output is intentionally not saved.
*/

import Foundation

struct PlexusProject: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var blocks: [CodeBlock]
    var modifiedAt = Date()
    // Missing in older saves; those projects use the app default until configured.
    var stepDuration: Double?

    static let stepDurationRange = 0.01...2.0
    static let defaultStepDuration = 0.65
}
