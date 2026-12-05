import SwiftUI

struct TreePanel: View {
    @Bindable var model: AppModel

    var body: some View {
        NavigationStack {
            Group {
                if model.roots.isEmpty {
                    ContentUnavailableView(
                        "Loading tree",
                        systemImage: "square.3.layers.3d",
                        description: Text("3D viewport will sync when ready")
                    )
                } else {
                    List {
                        ForEach(model.roots) { root in
                            TreeBranch(model: model, node: root, depth: 0)
                        }
                    }
                    .listStyle(.sidebar)
                }
            }
            .navigationTitle("Tree")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        model.showAll()
                    } label: {
                        Label("Show All", systemImage: "eye")
                    }
                    .disabled(model.roots.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        model.isolateSelection()
                    } label: {
                        Label("Isolate", systemImage: "scope")
                    }
                    .disabled(model.selectedNode == nil)
                }
            }
        }
    }
}

private struct TreeBranch: View {
    @Bindable var model: AppModel
    let node: AssemblyNode
    let depth: Int
    @State private var expanded: Bool

    init(model: AppModel, node: AssemblyNode, depth: Int) {
        self.model = model
        self.node = node
        self.depth = depth
        _expanded = State(initialValue: depth < 2)
    }

    var body: some View {
        if let children = node.children, !children.isEmpty {
            DisclosureGroup(isExpanded: $expanded) {
                ForEach(children) { child in
                    TreeBranch(model: model, node: child, depth: depth + 1)
                }
            } label: {
                TreeRow(model: model, node: node)
            }
        } else {
            TreeRow(model: model, node: node)
        }
    }
}

private struct TreeRow: View {
    @Bindable var model: AppModel
    let node: AssemblyNode

    private var hidden: Bool { model.isHidden(node) }
    private var ghosted: Bool { model.isGhosted(node) }
    private var selected: Bool { model.selectedNode?.id == node.id }

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: node.isPart ? "cube" : "square.3.layers.3d")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(node.isPart ? Color.secondary : Color.accentColor)
                .frame(width: 18)

            Text(node.name)
                .font(.system(size: 14, weight: selected ? .semibold : .regular))
                .lineLimit(1)
                .foregroundStyle(hidden ? Color.secondary : Color.primary)
                .opacity(hidden ? 0.55 : 1)

            Spacer(minLength: 8)

            if ghosted {
                Image(systemName: "circle.lefthalf.filled")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Button {
                model.toggleVisibility(node)
            } label: {
                Image(systemName: hidden ? "eye.slash" : "eye")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(hidden ? Color.secondary : Color.primary.opacity(0.7))
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.format(hidden ? "Show %@" : "Hide %@", node.name))

            Button {
                model.toggleGhost(node)
            } label: {
                Image(systemName: ghosted ? "circle" : "circle.lefthalf.filled")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ghosted ? Color.accentColor : Color.primary.opacity(0.7))
                    .frame(width: 26, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.format(ghosted ? "Restore %@" : "Ghost %@", node.name))
        }
        .contentShape(Rectangle())
        .onTapGesture {
            model.select(node)
        }
        .contextMenu {
            Button {
                model.select(node)
                model.bridge.frameAll()
            } label: {
                Label("Focus", systemImage: "viewfinder")
            }
            Button {
                model.select(node)
                model.isolateSelection()
            } label: {
                Label("Isolate", systemImage: "scope")
            }
            Button {
                model.toggleVisibility(node)
            } label: {
                Label(L10n.text(hidden ? "Show" : "Hide"), systemImage: hidden ? "eye" : "eye.slash")
            }
            Button {
                model.toggleGhost(node)
            } label: {
                Label(
                    L10n.text(ghosted ? "Restore" : "Ghost"),
                    systemImage: ghosted ? "circle" : "circle.lefthalf.filled"
                )
            }
        }
        .listRowBackground(selected ? Color.accentColor.opacity(0.14) : Color.clear)
    }
}
