/*
Purpose: Coordinates editing, presentation data, execution, and project autosave.
MVVM: ContentView owns this observable view model with @State. Child views borrow
it; InspectorView uses @Bindable. Program/CodeBlock hold rules and data, while
ProjectLibraryViewModel writes project snapshots and SettingsViewModel supplies preferences.
Functions:
- init(project:library:settings:) connects dependencies and restores blocks with fresh runtime state.
- saveProject() saves changed blocks or project timing, updates the date, and reports failures.
  Opening or leaving an unchanged editor never republishes the project library.
- flowScale(in:) calculates a nonnegative scale that fits flowBounds inside a viewport.
- color(for:) and symbol(for:) translate block kinds into SwiftUI colors and SF Symbols.
- add(_:x:y:) inserts a bounded block, enforces one Start, and clears execution state.
- acceptDrop(_:at:) validates drag data, inserts it at canvas coordinates, and reports acceptance.
- select(_:) selects a block or connects a pending output to it.
- beginConnection(_:otherwise:) records which output awaits a destination.
- move(_:by:) applies a drag translation within the canvas limits.
- deleteSelected() removes the selected block and references to it.
- disconnectSelected() clears the selected block's outgoing connections.
- step() executes one model step, restarting finished programs when needed.
- run() resets and starts a runtime session; input programs remain live while waiting.
- receiveInput(_:) queues up to 16 presses while live and starts an idle executor.
- executePendingPaths() executes Start and queued event paths serially; no idle polling.
- inputSymbol(for:) translates a direction into its SF Symbol.
- inputDirections exposes only event controls present in the graph.
- setInputPressed(_:pressed:) tracks arrow holds and queues each initial press.
- pulseInput(_:) supplies a timed hold for assistive activation.
- startMotionIfNeeded() advances continuous movement using elapsed clock time.
- stop() cancels execution, motion, pulses, and queued presses without clearing output.
- reset() stops execution and clears runtime/connection state.
- loadExample() replaces the current graph with Program.example.
- newProgram() replaces the graph with one Start block.
Properties and observers:
- program.didSet autosaves only when blocks change, not on every execution step.
- projectName, blocks, and selectedBlock expose model data to views.
- selectedValue and selectedComparison get/set the selection, resetting execution after edits.
- flowBounds encloses all nodes and their connections with visual margins.
- stageColor translates the program's color name into a display color.
Selection, connection, status, and running properties are observed by their consuming views.
*/

import SwiftUI

@MainActor
@Observable
class EditorViewModel {
    var program = Program.example {
        didSet {
            if program.blocks != oldValue.blocks { saveProject() }
        }
    }
    let settings: SettingsViewModel
    private var project: PlexusProject?
    private var library: ProjectLibraryViewModel?
    var projectName: String { project?.name ?? "Editor" }
    var saveError: String?
    private var savedStepDuration: Double?
    var stepDuration: Double {
        get { savedStepDuration ?? settings.stepDuration }
        set {
            guard PlexusProject.stepDurationRange.contains(newValue) else { return }
            savedStepDuration = newValue
            saveProject()
        }
    }

    init(project: PlexusProject? = nil, library: ProjectLibraryViewModel? = nil,
         settings: SettingsViewModel? = nil) {
        self.settings = settings ?? SettingsViewModel()
        self.project = project
        self.library = library
        savedStepDuration = project?.stepDuration.flatMap {
            PlexusProject.stepDurationRange.contains($0) ? $0 : nil
        }
        if let project {
            program = Program(blocks: project.blocks)
            program.reset()
        }
    }

    func saveProject() {
        guard var saved = project, let library else { return }
        // Destination views may be constructed repeatedly during navigation.
        // Never publish a library change merely because an editor was constructed.
        guard saved.blocks != program.blocks || saved.stepDuration != savedStepDuration else { return }
        saved.blocks = program.blocks
        saved.stepDuration = savedStepDuration
        saved.modifiedAt = Date()
        if library.save(saved) {
            project = saved
            saveError = nil
        } else {
            saveError = library.errorMessage
        }
    }
    var selectedID: UUID?
    var connectionSource: UUID?
    var connectingOtherwise = false
    var isRunning = false
    var status = "Select a block to edit."
    private var runTask: Task<Void, Never>?
    private var motionTask: Task<Void, Never>?
    private var inputPulses: [InputDirection: Task<Void, Never>] = [:]
    private var pendingInputs: [InputDirection] = []
    var inputDirections: [InputDirection] { program.inputDirections }

    func inputSymbol(for direction: InputDirection) -> String {
        "arrow." + direction.rawValue
    }

    func receiveInput(_ direction: InputDirection) {
        guard isRunning, !program.sessionEnded, inputDirections.contains(direction), pendingInputs.count < 16 else { return }
        pendingInputs.append(direction)
        if runTask == nil { executePendingPaths() }
    }

    func setInputPressed(_ direction: InputDirection, pressed: Bool) {
        guard isRunning else { return }
        inputPulses[direction]?.cancel()
        inputPulses[direction] = nil
        program.setInputHeld(direction, held: pressed)
        if pressed { receiveInput(direction) }
        if !program.hasSimulationMotion {
            motionTask?.cancel()
            motionTask = nil
        }
    }

    // Assistive activation supplies a short hold; named actions also allow an indefinite hold.
    func pulseInput(_ direction: InputDirection) {
        setInputPressed(direction, pressed: true)
        inputPulses[direction] = Task { @MainActor [weak self] in
            do { try await Task.sleep(for: .seconds(1)) }
            catch { return }
            self?.setInputPressed(direction, pressed: false)
        }
    }

    private func startMotionIfNeeded() {
        guard motionTask == nil, program.hasSimulationMotion else { return }
        motionTask = Task { @MainActor [weak self] in
            let clock = ContinuousClock()
            var previous = clock.now
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(16)) }
                catch { return }
                guard let self, self.isRunning, self.program.hasSimulationMotion else { break }
                let now = clock.now
                let elapsed = previous.duration(to: now).components
                previous = now
                // Cap a delayed frame so resuming from suspension cannot teleport the character.
                let seconds = min(0.1, Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18)
                self.program.advanceMotion(seconds: seconds)
                if self.program.sessionEnded {
                    self.stop()
                    return
                }
            }
            self?.motionTask = nil
        }
    }

    var blocks: [CodeBlock] { program.blocks }
    var selectedBlock: CodeBlock? { blocks.first { $0.id == selectedID } }
    var selectedValue: String {
        get { selectedBlock?.value ?? "" }
        set {
            guard !isRunning, let index = program.blocks.firstIndex(where: { $0.id == selectedID }) else { return }
            program.blocks[index].value = newValue
            program.reset()
        }
    }
    var selectedComparison: ComparisonOperator {
        get { selectedBlock?.comparisonOperator ?? .greaterThanOrEqual }
        set {
            guard !isRunning,
                  let index = program.blocks.firstIndex(where: { $0.id == selectedID }),
                  [.condition, .ifVariable].contains(program.blocks[index].kind) else { return }
            program.blocks[index].comparisonOperator = newValue
            program.reset()
        }
    }

    // Include the full 200 × 100 cards, borders, and shadow margins.
    // Connections stay within these extents because they use orthogonal segments.
    var flowBounds: CGRect {
        guard let first = blocks.first else {
            return CGRect(x: 0, y: 0, width: 232, height: 132)
        }
        var bounds = CGRect(x: first.x - 116, y: first.y - 66, width: 232, height: 132)
        for block in blocks.dropFirst() {
            bounds = bounds.union(CGRect(x: block.x - 116, y: block.y - 66, width: 232, height: 132))
        }
        return bounds
    }

    var canvasSize: CGSize {
        CGSize(width: max(880, flowBounds.maxX + 140), height: max(1040, flowBounds.maxY + 140))
    }

    func flowScale(in size: CGSize) -> CGFloat {
        let bounds = flowBounds
        return max(0, min(1, (size.width - 12) / bounds.width, (size.height - 12) / bounds.height))
    }

    var stageColor: Color {
        switch program.characterColor {
        case "blue": .blue
        case "pink": .pink
        default: .mint
        }
    }
    func color(for kind: BlockKind) -> Color {
        if kind.isBranch { return PlexusTheme.warning }
        switch kind.category {
        case .events, .control: return PlexusTheme.accent
        case .variables: return .purple
        case .movement, .output: return .pink
        case .map: return .blue
        case .entities: return .orange
        case .all: return PlexusTheme.accent
        }
    }

    func symbol(for kind: BlockKind) -> String { kind.symbol }

    func argument(_ parameter: BlockParameter) -> String {
        selectedBlock?.argument(parameter) ?? ""
    }

    func setArgument(_ parameter: BlockParameter, value: String) {
        guard !isRunning, let index = program.blocks.firstIndex(where: { $0.id == selectedID }) else { return }
        program.blocks[index].setArgument(parameter, to: value)
        program.reset()
    }

    func add(_ kind: BlockKind, x: Double = 360, y: Double = 400) {
        guard !isRunning else { return }
        guard !kind.isEntryPoint || !blocks.contains(where: { $0.kind == kind }) else {
            status = "A program has one entry block of each kind."
            return
        }
        let block = CodeBlock(kind: kind, value: kind.defaultValue,
                              x: min(8000, max(110, x)), y: min(8000, max(70, y)))
        program.blocks.append(block)
        selectedID = block.id
        program.reset()
        status = "Added \(kind.title). Connect it using an output button."
    }
    func acceptDrop(_ strings: [String], at point: CGPoint) -> Bool {
        guard !isRunning, let string = strings.first,
              let kind = BlockKind(rawValue: string) else { return false }
        let previousCount = blocks.count
        add(kind, x: point.x, y: point.y)
        return blocks.count > previousCount
    }
    func select(_ block: CodeBlock) {
        guard !isRunning else { return }
        if let source = connectionSource {
            guard source != block.id, !block.kind.isEntryPoint else {
                status = "Choose a non-entry block as the destination."
                return
            }
            if let index = program.blocks.firstIndex(where: { $0.id == source }) {
                if connectingOtherwise { program.blocks[index].otherwise = block.id }
                else { program.blocks[index].next = block.id }
            }
            connectionSource = nil
            program.reset()
            status = "Connected. Run your program to follow the flow."
        }
        selectedID = block.id
    }
    func beginConnection(_ block: CodeBlock, otherwise: Bool = false) {
        guard !isRunning else { return }
        connectionSource = block.id
        connectingOtherwise = otherwise
        status = "Tap the destination block to connect. Tap Cancel to stop."
    }
    func move(_ block: CodeBlock, by translation: CGSize) {
        guard !isRunning, let index = program.blocks.firstIndex(where: { $0.id == block.id }) else { return }
        program.blocks[index].x = min(8000, max(110, block.x + translation.width))
        program.blocks[index].y = min(8000, max(70, block.y + translation.height))
    }
    func deleteSelected() {
        guard !isRunning, let id = selectedID else { return }
        program.blocks.removeAll { $0.id == id }
        for index in program.blocks.indices {
            if program.blocks[index].next == id { program.blocks[index].next = nil }
            if program.blocks[index].otherwise == id { program.blocks[index].otherwise = nil }
        }
        selectedID = nil
        connectionSource = nil
        program.reset()
    }
    func disconnectSelected() {
        guard !isRunning, let index = program.blocks.firstIndex(where: { $0.id == selectedID }) else { return }
        program.blocks[index].next = nil
        program.blocks[index].otherwise = nil
        program.reset()
    }
    func step() {
        guard !isRunning else { return }
        connectionSource = nil
        if program.isFinished { program.reset() }
        program.step()
    }
    func run() {
        guard !isRunning else { return }
        connectionSource = nil
        pendingInputs = []
        program.reset()
        isRunning = true
        executePendingPaths()
    }

    private func executePendingPaths() {
        guard runTask == nil else { return }
        runTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                if self.program.isFinished {
                    guard !self.pendingInputs.isEmpty else { break }
                    let direction = self.pendingInputs.removeFirst()
                    guard self.program.beginInput(direction) else { continue }
                }
                self.program.step()
                if self.program.sessionEnded {
                    self.stop()
                    return
                }
                self.startMotionIfNeeded()
                let delay = self.program.delayAfterStep ?? self.stepDuration
                do { try await Task.sleep(for: .seconds(delay)) }
                catch { return }
            }
            guard !Task.isCancelled else { return }
            self.runTask = nil
            // Input-driven programs stay live without a polling task while idle.
            self.isRunning = !self.program.sessionEnded && (!self.inputDirections.isEmpty || self.program.hasSimulationMotion)
        }
    }

    func stop() {
        motionTask?.cancel()
        motionTask = nil
        for pulse in inputPulses.values { pulse.cancel() }
        inputPulses = [:]
        program.stopMotion()
        runTask?.cancel()
        runTask = nil
        pendingInputs = []
        isRunning = false
    }
    func reset() {
        stop()
        program.reset()
        connectionSource = nil
        status = "Ready."
    }
    func loadExample() {
        reset()
        program = .example
        selectedID = nil
    }
    func newProgram() {
        reset()
        program = Program()
        selectedID = nil
        add(.start, x: 360, y: 85)
    }
}
