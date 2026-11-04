/*
Purpose: Loads, creates, saves, and deletes projects in the local library.
MVVM: HomeView owns this observable view model; project screens read its projects
and errors. EditorViewModel delegates autosave here using PlexusProject models.
Functions:
- init(directory:) chooses the supplied directory or app Documents folder and calls load().
- load() creates the directory, decodes project JSON files, sorts by modification date,
  and reports unreadable files without deleting them.
- create(name:useExample:) rejects blank names, builds a new or example project,
  saves it, and returns the project only if saving succeeds.
- save(_:) atomically writes JSON, updates/sorts the published list, and returns success.
Persistence uses Foundation file APIs beyond the course's in-memory examples.
*/

import SwiftUI

@MainActor
@Observable
class ProjectLibraryViewModel {
    private(set) var projects: [PlexusProject] = []
    var errorMessage: String?
    private let directory: URL

    init(directory: URL? = nil) {
        self.directory = directory ?? URL.documentsDirectory.appending(path: "PlexusProjects")
        load()
    }

    func load() {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let urls = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            var loaded: [PlexusProject] = []
            for url in urls where url.pathExtension == "json" {
                do {
                    loaded.append(try JSONDecoder().decode(PlexusProject.self, from: Data(contentsOf: url)))
                } catch {
                    errorMessage = "Could not open \(url.lastPathComponent). The saved file has been kept."
                }
            }
            projects = loaded.sorted { $0.modifiedAt > $1.modifiedAt }
        } catch {
            errorMessage = "Could not read projects: \(error.localizedDescription)"
        }
    }

    func create(name: String, useExample: Bool, useGameExample: Bool = false,
                stepDuration: Double = PlexusProject.defaultStepDuration) -> PlexusProject? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard PlexusProject.stepDurationRange.contains(stepDuration) else {
            errorMessage = "Step interval must be from 0.01 to 2 seconds."
            return nil
        }
        let blocks = useGameExample ? Program.gameExample.blocks : useExample ? Program.example.blocks : [
            CodeBlock(kind: .start, value: "", x: 360, y: 85)
        ]
        let project = PlexusProject(name: trimmed, blocks: blocks, stepDuration: stepDuration)
        return save(project) ? project : nil
    }

    /// Update the list only after the saved file has been removed successfully.
    @discardableResult
    func delete(_ project: PlexusProject) -> Bool {
        let url = directory.appending(path: "\(project.id.uuidString).json")
        do {
            try FileManager.default.removeItem(at: url)
        } catch let error as CocoaError where error.code == .fileNoSuchFile {
            // A file already removed outside the app should not leave a stale row.
        } catch {
            errorMessage = "Could not delete \(project.name): \(error.localizedDescription)"
            return false
        }
        projects.removeAll { $0.id == project.id }
        errorMessage = nil
        return true
    }

    @discardableResult
    func save(_ project: PlexusProject) -> Bool {
        do {
            let data = try JSONEncoder().encode(project)
            try data.write(to: directory.appending(path: "\(project.id.uuidString).json"), options: .atomic)
            // Publish once, without temporarily removing the active navigation row.
            var updatedProjects = projects
            if let index = updatedProjects.firstIndex(where: { $0.id == project.id }) {
                updatedProjects[index] = project
            } else {
                updatedProjects.append(project)
            }
            projects = updatedProjects.sorted { $0.modifiedAt > $1.modifiedAt }
            errorMessage = nil
            return true
        } catch {
            errorMessage = "Could not save \(project.name): \(error.localizedDescription)"
            return false
        }
    }
}
