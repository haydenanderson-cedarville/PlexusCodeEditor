/*
Output chrome has fixed layout bands. Message, log, and variable changes never
participate in character or map layout.
*/
import SwiftUI

struct ProgramPreviewView: View {
    let viewModel: EditorViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingState = false

    var body: some View {
        GeometryReader { geometry in
            let header = min(76, geometry.size.height * 0.25)
            let footer = min(104, geometry.size.height * 0.35)
            let stageHeight = max(0, geometry.size.height - header - footer)
            let scale = max(0, min(1, geometry.size.width / 268, stageHeight / 268))
            ZStack {
                if let map = viewModel.program.map {
                    GameMapView(map: map, entities: viewModel.program.entities,
                                player: CGPoint(x: viewModel.program.characterX, y: viewModel.program.characterY),
                                playerColor: viewModel.stageColor,
                                continuouslyMoving: viewModel.program.hasContinuousMotion)
                        .frame(width: geometry.size.width, height: stageHeight)
                        .position(x: geometry.size.width / 2, y: header + stageHeight / 2)
                        .transition(.opacity)
                } else {
                    PlayerCharacterView(color: viewModel.stageColor)
                        .frame(width: 68, height: 68)
                        .scaleEffect(scale)
                        .position(x: geometry.size.width / 2 + viewModel.program.characterX * scale,
                                  y: header + stageHeight / 2 + viewModel.program.characterY * scale)
                        .animation(movementAnimation, value: viewModel.program.characterX)
                        .animation(movementAnimation, value: viewModel.program.characterY)
                        .accessibilityElement(children: .ignore)
                        .accessibilityHidden(false)
                        .accessibilityLabel("Program character")
                        .accessibilityValue("X \(viewModel.program.characterX.formatted()), Y \(viewModel.program.characterY.formatted())")
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .overlay(alignment: .top) {
                Text(viewModel.program.message)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity)
                    .padding(8)
                    .contentTransition(.opacity)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Counter: \(viewModel.program.counter)").contentTransition(.numericText())
                        Button("State", systemImage: "list.bullet") { showingState = true }
                    }
                    if let entry = viewModel.program.log.last {
                        Text(entry.text).lineLimit(2)
                    }
                }
                .font(.caption.monospaced())
                .foregroundStyle(PlexusTheme.accent)
                .padding(.trailing, viewModel.inputDirections.isEmpty ? 0 : 148)
                .padding(8)
            }
            .overlay(alignment: .bottomTrailing) {
                if !viewModel.inputDirections.isEmpty {
                    DirectionControlsView(viewModel: viewModel).padding(8)
                }
            }
        }
        .background(PlexusTheme.panel)
        .clipped()
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: viewModel.program.map)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: viewModel.program.message)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: viewModel.program.characterColor)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: viewModel.program.counter)
        .sheet(isPresented: $showingState) { GameStateView(viewModel: viewModel) }
    }

    private var movementAnimation: Animation? {
        reduceMotion ? nil : .linear(duration: viewModel.program.hasContinuousMotion ? 1.0 / 60 : 0.22)
    }
}
