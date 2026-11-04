/*
Purpose: Lists saved projects and links to their editors.
MVVM: Reads projects/errors from the borrowed ProjectLibraryViewModel.
Each row passes its project and shared dependencies directly to ContentView.
Computed property:
- body displays project names, block counts, dates, and an empty/error state.
Each NavigationLink presents the editor directly. Swipe-to-delete and Edit actions
remove saved projects through the library, retaining its error message on failure.
*/

import SwiftUI

struct ProjectListView: View {
    let library: ProjectLibraryViewModel
    let settings: SettingsViewModel

    var body: some View {
        List {
            if library.projects.isEmpty {
                Text("No saved projects. Create a project from the home menu.")
                    .foregroundStyle(.secondary)
            }
            ForEach(library.projects) { project in
                NavigationLink {
                    ContentView(project: project, library: library, settings: settings)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(project.name).font(.headline)
                        Text("\(project.blocks.count) blocks • \(project.modifiedAt.formatted(date: .abbreviated, time: .shortened))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(PlexusTheme.panel)
            }
            .onDelete { offsets in
                // Capture the projects before deletion changes the collection's indices.
                let projectsToDelete = offsets.map { library.projects[$0] }
                for project in projectsToDelete {
                    if !library.delete(project) { break }
                }
            }
            if let error = library.errorMessage {
                Text(error).foregroundStyle(.red)
            }
        }
        .scrollContentBackground(.hidden)
        .background(PlexusTheme.background)
        .navigationTitle("Open project")
        .toolbar { EditButton() }
    }
}
