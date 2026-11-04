/*
Purpose: Collects a project name and optional example-program choice.
MVVM: Borrows ProjectLibraryViewModel and settings; @State owns temporary form inputs
and the newly created project's ID.
Computed property and actions:
- body builds the form and disables creation for blank names or an already-created project.
- Create project calls library.create(name:useExample:) and stores the returned ID.
- Open editor looks up the created project and presents ContentView directly.
Errors are read from the library. There are no separate functions.
*/

import SwiftUI

struct NewProjectView: View {
    let library: ProjectLibraryViewModel
    let settings: SettingsViewModel
    @State private var name = ""
    @State private var template = "Blank"
    @State private var createdID: UUID?

    var body: some View {
        Form {
            Section("Project") {
                TextField("Project name", text: $name)
                Picker("Template", selection: $template) {
                    Text("Blank").tag("Blank")
                    Text("Branching example").tag("Branching")
                    Text("Game example").tag("Game")
                }
                if template == "Game" {
                    Text("A scrolling map with walls, a patrolling enemy, a goal, variables, a loop, and four arrow controls. Wait for setup to finish, then hold the arrows to reach the flag.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Section {
                Button("Create project") {
                    createdID = library.create(name: name, useExample: template == "Branching", useGameExample: template == "Game", stepDuration: settings.stepDuration)?.id
                }
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || createdID != nil)
                if let id = createdID,
                   let project = library.projects.first(where: { $0.id == id }) {
                    NavigationLink("Open editor") {
                        ContentView(project: project, library: library, settings: settings)
                    }
                }
            }
            if let error = library.errorMessage {
                Section { Text(error).foregroundStyle(.red) }
            }
        }
        .scrollContentBackground(.hidden)
        .background(PlexusTheme.background)
        .navigationTitle("New project")
    }
}
