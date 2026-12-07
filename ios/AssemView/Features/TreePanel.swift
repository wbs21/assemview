import SwiftUI

struct TreePanel: View {
    @Bindable var model: AppModel
    var compact = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Button {
                    model.showAll()
                } label: {
                    Image(systemName: "eye")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 28, height: 28)
                        .background(.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(model.roots.isEmpty)
                .accessibilityLabel(Text("Show All"))

                Spacer(minLength: 2)

                Text("Tree")
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)

                Spacer(minLength: 2)

                Button {
                    model.isolateSelection()
                } label: {
                    Image(systemName: "scope")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 28, height: 28)
                        .background(.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(model.selectedNode == nil)
                .accessibilityLabel(Text("Isolate"))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)

            Divider()
                .overlay(.white.opacity(0.08))

            Group {
                if model.roots.isEmpty {
                    ContentUnavailableView(
                        "Loading tree",
                        systemImage: "square.3.layers.3d",
                        description: Text("3D viewport will sync when ready")
                    )
                } else {
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(model.roots) { root in
                                TreeBranch(
                                    model: model,
                                    node: root,
                                    depth: 0,
                                    compact: compact
                                )
                            }
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 8)
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .background(Color.clear)
        }
        .background(Color.clear)
    }
}

private struct TreeBranch: View {
    @Bindable var model: AppModel
    let node: AssemblyNode
    let depth: Int
    let compact: Bool
    @State private var expanded: Bool

    init(model: AppModel, node: AssemblyNode, depth: Int, compact: Bool) {
        self.model = model
        self.node = node
        self.depth = depth
        self.compact = compact
        _expanded = State(initialValue: depth < 2)
    }

    var body: some View {
        if let children = node.children, !children.isEmpty {
            DisclosureGroup(isExpanded: $expanded) {
                ForEach(children) { child in
                    TreeBranch(
                        model: model,
                        node: child,
                        depth: depth + 1,
                        compact: compact
                    )
                }
            } label: {
                TreeRow(model: model, node: node, compact: compact)
            }
        } else {
            TreeRow(model: model, node: node, compact: compact)
        }
    }
}

private struct TreeRow: View {
    @Bindable var model: AppModel
    let node: AssemblyNode
    let compact: Bool

    private var hidden: Bool { model.isHidden(node) }
    private var ghosted: Bool { model.isGhosted(node) }
    private var selected: Bool { model.selectedNode?.id == node.id }

    var body: some View {
        Group {
            if compact {
                compactContent
            } else {
                regularContent
            }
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
                Label(model.isIsolated(node) ? "Show All" : "Isolate", systemImage: "scope")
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
        .padding(.horizontal, 4)
        .padding(.vertical, 6)
        .background(
            selected ? Color.accentColor.opacity(0.14) : Color.clear,
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
    }

    private var regularContent: some View {
        HStack(spacing: 4) {
            nodeIcon

            nodeName

            Spacer(minLength: 8)

            if ghosted {
                Image(systemName: "circle.lefthalf.filled")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            visibilityButton
            ghostButton
        }
    }

    private var compactContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                nodeIcon
                nodeName
                Spacer(minLength: 0)
            }

            HStack(spacing: 6) {
                visibilityButton
                ghostButton
            }
            .padding(.leading, 20)
        }
    }

    private var nodeIcon: some View {
        Image(systemName: node.isPart ? "cube" : "square.3.layers.3d")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(node.isPart ? Color.secondary : Color.accentColor)
            .frame(width: 15)
    }

    private var nodeName: some View {
        Text(node.name)
            .font(.system(size: 13, weight: selected ? .semibold : .regular))
            .lineLimit(1)
            .foregroundStyle(hidden ? Color.secondary : Color.primary)
            .opacity(hidden ? 0.55 : 1)
    }

    private var visibilityButton: some View {
        Button {
            model.toggleVisibility(node)
        } label: {
            Image(systemName: hidden ? "eye.slash" : "eye")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(hidden ? Color.secondary : Color.primary.opacity(0.7))
                .frame(width: compact ? 26 : 22, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.format(hidden ? "Show %@" : "Hide %@", node.name))
    }

    private var ghostButton: some View {
        Button {
            model.toggleGhost(node)
        } label: {
            Image(systemName: ghosted ? "circle" : "circle.lefthalf.filled")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(ghosted ? Color.accentColor : Color.primary.opacity(0.7))
                .frame(width: compact ? 26 : 20, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.format(ghosted ? "Restore %@" : "Ghost %@", node.name))
    }
}
