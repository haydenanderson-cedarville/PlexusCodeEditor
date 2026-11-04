import SwiftUI

struct GuideView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Editor guide").font(.largeTitle.bold())
                    GuideSectionView(title: "Build and connect", text: "Choose a block category, then tap or drag a block onto the canvas. Drag blocks to arrange them. Tap Connect, then a destination. Double-tap a block for labeled settings. If blocks have Yes/No outputs.")
                    GuideSectionView(title: "Run, Step, and Wait", text: "Run follows Start and then listens for arrow events. Project settings in the editor toolbar saves this project's step interval (0.01...2 seconds); app Settings supplies the default for new projects. Step executes one block manually. Wait pauses its path for 0...60 seconds during Run; player movement and enemies continue. Stop freezes the game; Run starts fresh. Reset clears runtime state while keeping the graph.")
                    GuideSectionView(title: "Repeat", text: "Set 0...100 repetitions. Connect Body to your sequence and its last block back to Repeat. Connect Done to the next action. Nested Repeat blocks work the same way. A path stops after 10000 operations to catch accidental infinite loops.")
                    GuideSectionView(title: "Movement and position", text: "Move horizontally/vertically use signed distances. Set position accepts an absolute X/Y and target player or a named entity. Positive X goes right; positive Y goes down. Without a map, player coordinates stay in −100...100 points.")
                    GuideSectionView(title: "Hold to move", text: "Connect an arrow event to Move X while held or Move Y while held. Hold the arrow during Run; release to stop. Speed uses tiles/second on maps, points/second otherwise. For example, Up → Move Y while held (−3) moves up three tiles each second. Continuous motion starts when execution reaches that block.")
                    GuideSectionView(title: "Maps and camera", text: "Define map sets 2...64 columns and rows, clears existing entities, and places the player at (0, 0). Tile coordinates start at the top-left. Scrollable maps render at 40 points per tile and follow the player. Pan to explore, then turn Follow player back on. With scrolling off, the whole map fits the stage. Text and controls stay outside the movement area.")
                    GuideSectionView(title: "Entities and walls", text: "Define a map before spawning enemies, goals, or walls. Give each a name such as guard1. Reusing a name replaces the entity. Walls are solid rectangular groups of whole tiles extending right and down from their X/Y origin. Spawn locations must be unoccupied by walls. Set position, Move entity, Entity velocity, and Remove entity address entities by name.")
                    GuideSectionView(title: "Enemies and outcomes", text: "Enemies can patrol at signed X/Y speeds from −20...20 tiles/second, bouncing at walls and map edges. Contact is configurable: none, win, or lose. Enemies default to lose; goals default to win. Win game and Lose game also end a session explicitly. For custom conditions, use contact None, If touching or If variable, and connect to Win/Lose. If at edge tests boundaries. If touching accepts an entity name or player/enemy/goal/wall.")
                    GuideSectionView(title: "Variables and random values", text: "Set variable creates a number; Add and If require an existing number. Owner is global, player, or an entity name. Initial entity variables use health=3,damage=1. Number fields accept $score, $counter, $player.health, or $guard1.health. Random number stores an inclusive whole-number result. The State panel shows global, player, and entity variables. Coordinates can use variable references too.")
                    GuideSectionView(title: "Try a game", text: "Create a project with the Game example template. Wait for the setup message, then hold the arrows to reach the yellow flag and avoid the red guard. Walls block the player. Try changing enemy speed, contact behavior, map dimensions, or initial health. Changes save automatically on this device.")
                }
                .padding(24)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .background(PlexusTheme.background)
            .navigationTitle("Plexus guide")
        }
    }
}

private struct GuideSectionView: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).foregroundStyle(PlexusTheme.accent)
            Text(text)
        }
    }
}
