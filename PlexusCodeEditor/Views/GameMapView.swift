import SwiftUI

struct GameMapView: View {
    let map: GameMap
    let entities: [GameEntity]
    let player: CGPoint
    let playerColor: Color
    let continuouslyMoving: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var position = ScrollPosition()
    @State private var followsPlayer = true

    private var cameraAnimation: Animation? {
        reduceMotion ? nil : .linear(duration: continuouslyMoving ? 1.0 / 60 : 0.22)
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text("\(map.columns) × \(map.rows) tiles").font(.caption.monospaced())
                Spacer()
                if map.scrollable {
                    Toggle("Follow player", isOn: $followsPlayer)
                        .toggleStyle(.button)
                        .font(.caption)
                } else {
                    Text("Fitted map").font(.caption).foregroundStyle(.secondary)
                }
            }
            GeometryReader { geometry in
                if map.scrollable {
                    ScrollView([.horizontal, .vertical]) {
                        MapSceneView(map: map, entities: entities, player: player,
                                     playerColor: playerColor, tileSize: 40,
                                     continuouslyMoving: continuouslyMoving)
                    }
                    .scrollPosition($position)
                    .onChange(of: player, initial: true) { _, _ in follow(in: geometry.size) }
                    .onChange(of: geometry.size) { _, _ in follow(in: geometry.size) }
                    .onChange(of: followsPlayer) { _, _ in follow(in: geometry.size) }
                    .onScrollPhaseChange { _, phase in
                        if phase == .interacting { followsPlayer = false }
                    }
                } else {
                    let tile = max(0, min(geometry.size.width / Double(map.columns),
                                          geometry.size.height / Double(map.rows)))
                    MapSceneView(map: map, entities: entities, player: player,
                                 playerColor: playerColor, tileSize: tile,
                                 continuouslyMoving: continuouslyMoving)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                }
            }
            .clipped()
        }
        .padding(.horizontal, 8)
    }

    private func follow(in viewport: CGSize) {
        guard followsPlayer else { return }
        withAnimation(cameraAnimation) {
            position.scrollTo(x: max(0, (player.x + 0.5) * 40 - viewport.width / 2),
                              y: max(0, (player.y + 0.5) * 40 - viewport.height / 2))
        }
    }
}

private struct MapSceneView: View {
    let map: GameMap
    let entities: [GameEntity]
    let player: CGPoint
    let playerColor: Color
    let tileSize: CGFloat
    let continuouslyMoving: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var playerAnimation: Animation? {
        reduceMotion ? nil : .linear(duration: continuouslyMoving ? 1.0 / 60 : 0.22)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(PlexusTheme.background)
            MapGridShape(columns: map.columns, rows: map.rows)
                .stroke(PlexusTheme.accent.opacity(0.22), lineWidth: 0.5)
                .accessibilityHidden(true)
            ForEach(entities) { entity in
                MapEntityView(entity: entity, tileSize: tileSize)
                    .position(x: (entity.x + (entity.kind == .wall ? entity.width / 2 : 0.5)) * tileSize,
                              y: (entity.y + (entity.kind == .wall ? entity.height / 2 : 0.5)) * tileSize)
                    .transition(.scale.combined(with: .opacity))
                    .animation(reduceMotion ? nil : .linear(duration: entity.velocityX != 0 || entity.velocityY != 0 ? 1.0 / 60 : 0.22), value: entity)
            }
            PlayerCharacterView(color: playerColor)
                .frame(width: tileSize * 0.6, height: tileSize * 0.6)
                .position(x: (player.x + 0.5) * tileSize, y: (player.y + 0.5) * tileSize)
                .animation(playerAnimation, value: player)
                .accessibilityElement(children: .ignore)
                .accessibilityHidden(false)
                .accessibilityLabel("Program character")
                .accessibilityValue("X \(Double(player.x).formatted(.number.precision(.fractionLength(1)))), Y \(Double(player.y).formatted(.number.precision(.fractionLength(1))))")
        }
        .frame(width: Double(map.columns) * tileSize, height: Double(map.rows) * tileSize)
        .clipped()
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: entities.map(\.id))
    }
}

private struct MapEntityView: View {
    let entity: GameEntity
    let tileSize: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: entity.kind == .wall ? 3 : 6)
                .fill(entity.kind == .wall ? Color.gray : entity.kind == .enemy ? Color.red : Color.yellow)
            if entity.kind != .wall {
                Image(systemName: entity.kind == .enemy ? "bolt.fill" : "flag.checkered")
                    .font(.system(size: max(1, tileSize * 0.35)))
                    .foregroundStyle(.black)
            }
        }
        .frame(width: max(0, tileSize * (entity.kind == .wall ? entity.width : 0.6) - (entity.kind == .wall ? 2 : 0)),
               height: max(0, tileSize * (entity.kind == .wall ? entity.height : 0.6) - (entity.kind == .wall ? 2 : 0)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entity.kind.rawValue) \(entity.id)")
        .accessibilityValue("X \(entity.x.formatted()), Y \(entity.y.formatted()), contact \(entity.contact.rawValue)")
    }
}

private struct MapGridShape: Shape {
    let columns: Int
    let rows: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for column in 0...columns {
            let x = rect.width * Double(column) / Double(columns)
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: rect.height))
        }
        for row in 0...rows {
            let y = rect.height * Double(row) / Double(rows)
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: rect.width, y: y))
        }
        return path
    }
}

struct PlayerCharacterView: View {
    let color: Color

    var body: some View {
        GeometryReader { geometry in
            RoundedRectangle(cornerRadius: geometry.size.width * 0.26)
                .fill(color.gradient)
                .overlay {
                    HStack(spacing: geometry.size.width * 0.24) {
                        Capsule().frame(width: geometry.size.width * 0.07, height: geometry.size.height * 0.19)
                        Capsule().frame(width: geometry.size.width * 0.07, height: geometry.size.height * 0.19)
                    }
                    .foregroundStyle(PlexusTheme.background)
                }
        }
        .accessibilityHidden(true)
    }
}
