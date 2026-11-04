# Plexus

A SwiftUI visual programming workspace based on the supplied ITM 3300 slides and Plexus project brief.

Run the app in Xcode. The home menu opens New project, Open project, Settings, and About. To try the example, enable “Start with example program” when creating a project. Change its Set counter block to 1 to take the other path.

## Using the editor

- Drag library blocks onto the canvas or tap to add them.
- Drag a canvas block to reposition it.
- Tap Connect (or Yes/No), then tap a destination block.
- Double-tap a block to open the inspector sheet and edit its value, disconnect its outputs, or delete it. Single-tap selects a connection destination.
- IF blocks support >=, =, <=, >, and <. Choose the comparison in the inspector; it saves with the block. Existing projects default to >=.
- The editor keeps the canvas above a fixed horizontal block library. Only the canvas and library scroll internally.
- Run and Step show program output in the top third and the flow canvas in the bottom two-thirds. The top navigation toolbar holds Run/Stop, Step, and Reset. Edit returns to the library layout; Reset clears execution without changing layouts.
- The execution flow automatically scales and centers all blocks and connections in its area. This overview is read-only; choose Edit to modify blocks at full size.
- Full screen expands the output and hides the flow/navigation toolbar. Show flow chart restores the split without restarting execution or clearing output.
- Create a named project, then choose Open editor. Open project lists projects saved on this device.
- Block edits save automatically, including values, positions, and connections. Execution state resets when reopening.
- Opening or leaving an unchanged editor does not save or update project dates. This prevents destination construction from repeatedly changing the observed project list. Each successful edit save publishes one updated list without temporarily removing the active row.
- Add directional entry blocks from the WASD-shaped library group and connect them to any operation. Only included directions appear at the bottom-right of output. Run enables these buttons; each press executes its connected path without implicit movement or resetting variables. Presses queue serially (up to 16); Stop clears pending presses. Input programs remain live after a path ends.
- Drag the small horizontal handle between output and flow to resize the panes. Full screen preserves the chosen split.
- Settings control System/Light/Dark appearance, grid visibility, and execution timing; these preferences persist across launches. Light uses white surfaces and dark text.

## Course patterns

Models contain data and execution rules and import only Foundation. EditorViewModel is the shared @Observable translator, owned with @State by ContentView and borrowed by child views. InspectorView uses @Bindable. Every view has its own Swift file. Layout, shapes, gestures, drag and drop, and animations follow the techniques in the slides.

Every Swift file starts with a purpose, MVVM connections, and descriptions of its functions, computed properties, and relevant action callbacks. Static views explain why they do not need their own view model. JSON asset catalogs and binary images retain their required formats.

Navigation follows Week 10: one NavigationStack with direct-destination NavigationLinks for the home menu and project editors. New and existing project links both present ContentView directly, avoiding a mixture of root-level value destinations and view destinations. Settings follow Week 11: Form, Toggle, Stepper, and @Bindable. Autosave is triggered by a didSet observer, as introduced in Week 6. Views remain separate files, borrowing shared view models as in Weeks 5–6.

Necessary additions beyond the slides:

- Codable, JSONEncoder/JSONDecoder, FileManager, and atomic Data writes preserve named projects across launches. UUIDs are decoded unchanged so connections remain valid. Each project has its own JSON file in the app's Documents/PlexusProjects folder.
- UserDefaults preserves the settings across launches.
- Task.sleep spaces execution steps without blocking the interface; @MainActor keeps observable state changes on the UI thread.
- defaultScrollAnchor(.top) initially centers the wide canvas horizontally so Start is visible on a phone. Drop handling stays on the canvas content so its coordinates remain correct while scrolling.
- The connected-block interpreter, coordinate limits, and input validation implement the project's specific behavior using the slides' structs, enums, arrays, functions, switches, and guards.

Plexus executes its twelve built-in block types, not arbitrary Swift source code. No external libraries are used.

Views are in Views/, program types in Models/, view models in ViewModels/, and reusable presentation styling in Styling/. The supplied logo is stored unchanged in Assets.xcassets/PlexusLogo.imageset. The purple and lavender theme is defined in PlexusTheme.swift with light/dark color assets in Assets.xcassets; remaining artwork uses SwiftUI shapes and SF Symbols.

## Verification

Xcode BuildProject succeeded. Xcode code snippets verified both condition branches, invalid numeric input, the 200-step execution limit, arithmetic, movement, color, message, finish, and reset. The iPhone preview rendered successfully. Touch interactions have not been exercised in a simulator.

The home-menu update also passed checks for project creation, autosave, reload, stable block IDs, execution through restored connections, and blank-name rejection. The branded home preview rendered successfully.

The fixed editor/execution layout update builds successfully. Both layout previews rendered and were visually inspected. Simulator launch/session failures prevented verifying drag-and-drop and double-tap gestures; the new drop-check snippet also timed out, so those runtime checks remain unverified.

Comparison and overview checks passed: 15 branch cases (below/equal/above for five operators), operator encoding/decoding, the legacy >= default, fit bounds at two viewport sizes, and an empty canvas. The execution preview shows the entire example flow in the bottom half.

Directional input checks passed for all four paths, repeated counter updates without resets, no implicit character movement, and JSON persistence of event blocks. Adaptive color assets and preferredColorScheme supply the necessary appearance support beyond the slide examples.

View-model checks also passed for queued presses, persistent idle input sessions, and Stop rejecting further input. Simulator checks confirmed Light appearance and that adding an Up event block creates the corresponding runtime control.

Simulator divider dragging changed output height from 33% to 51%; project navigation and reopening also worked. The final output-control overlay adjustment compiled but was not reinstalled for touch verification. A disposable UI Verification project remains in that simulator.
