import SwiftUI

struct BlockLibraryView: View {
    let viewModel: EditorViewModel
    @State private var category: BlockCategory = .all

    private var kinds: [BlockKind] {
        BlockKind.regularKinds.filter { category == .all || $0.category == category }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Blocks").font(.caption.bold())
                Spacer()
                Picker("Block category", selection: $category) {
                    ForEach(BlockCategory.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.menu)
            }
            .padding(.horizontal, 12)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    if category == .all || category == .events {
                        DirectionBlockLibraryView(viewModel: viewModel)
                    }
                    ForEach(kinds) { kind in
                        LibraryBlockView(kind: kind, viewModel: viewModel)
                            .frame(width: 180)
                    }
                }
                .padding(8)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(PlexusTheme.panel)
    }
}
