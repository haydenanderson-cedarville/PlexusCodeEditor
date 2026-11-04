/*
Purpose: Presents the logo and navigation to projects, settings, and About.
MVVM: Owns ProjectLibraryViewModel and SettingsViewModel with @State and shares
them with destination views. Individual project state is owned by ContentView.
Computed property and navigation callbacks:
- body builds the home menu in a NavigationStack.
- Menu NavigationLinks present their destination views directly in the shared stack.
  Project-opening links on those screens then present ContentView directly.
There are no separate functions. The #Preview displays the home menu.
*/

import SwiftUI

struct HomeView: View {
    @State private var library = ProjectLibraryViewModel()
    @State private var settings = SettingsViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    Image("PlexusLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 520)
                        .accessibilityLabel("Plexus")
                    VStack(spacing: 12) {
                        NavigationLink {
                            NewProjectView(library: library, settings: settings)
                        } label: {
                            HomeMenuRowView(title: "New project", symbol: "plus", prominent: true)
                        }
                        NavigationLink {
                            ProjectListView(library: library, settings: settings)
                        } label: {
                            HomeMenuRowView(title: "Open project", symbol: "folder")
                        }
                        NavigationLink {
                            SettingsView(viewModel: settings)
                        } label: {
                            HomeMenuRowView(title: "Settings", symbol: "gearshape")
                        }
                        NavigationLink {
                            AboutView()
                        } label: {
                            HomeMenuRowView(title: "About", symbol: "info.circle")
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: 440)
                }
                .frame(maxWidth: .infinity)
                .padding(28)
                .padding(.top, 36)
            }
            .background(PlexusTheme.background)
            .navigationTitle("")
        }
        .preferredColorScheme(settings.colorScheme)
        .tint(PlexusTheme.accent)
    }
}

#Preview {
    HomeView()
}
