import SwiftUI
import AppKit

// MARK: - 文件树

/// 文件树分区的三种显示方式。
enum BundleTreeDisplayMode: String, CaseIterable, Identifiable {
    case treemap
    case tree
    case both

    var id: String { rawValue }

    var title: L10n.Key {
        switch self {
        case .treemap: return .treeModeTreemap
        case .tree:    return .treeModeTree
        case .both:    return .treeModeBoth
        }
    }

    var symbol: String {
        switch self {
        case .treemap: return "square.grid.3x3"
        case .tree:    return "list.bullet.indent"
        case .both:    return "rectangle.split.2x1"
        }
    }
}

/// 「文件树 / 面积图」分区：可切换目录树、体积面积图或两者同时显示。
struct BundleTreeSection: View {
    let tree: BundleTree
    let bundleURL: URL
    let appIcon: NSImage?
    let onHide: () -> Void

    @State private var expanded: Set<String>
    @AppStorage("swiftlens.bundleTreeMode") private var modeRaw = BundleTreeDisplayMode.tree.rawValue
    /// 当前悬停的文件树路径 / 面积图路径，两边共用，用来高亮对应项。
    @State private var highlightedPath: String?

    init(tree: BundleTree, bundleURL: URL, appIcon: NSImage?,
         onHide: @escaping () -> Void) {
        self.tree = tree
        self.bundleURL = bundleURL
        self.appIcon = appIcon
        self.onHide = onHide
        _expanded = State(initialValue: Self.defaultExpanded(tree.root))
    }

    var body: some View {
        SectionView(sectionTitle, subtitle: subtitle,
                    leading: leadingActions,
                    trailing: mode == .treemap ? nil : headerActions) {
            VStack(alignment: .leading, spacing: 0) {
                if showsTreemap {
                    BundleTreemapView(tree: tree, bundleURL: bundleURL,
                                      highlightedPath: $highlightedPath,
                                      showsHeader: mode == .both)
                        .padding(.bottom, mode == .both ? 8 : 0)
                    if mode == .both {
                        Divider()
                            .padding(.bottom, 6)
                    }
                }
                if showsTree {
                    BundleNodeRow(node: tree.root,
                                  depth: 0,
                                  expanded: $expanded,
                                  totalSize: tree.root.size,
                                  bundleURL: bundleURL,
                                  appIcon: appIcon,
                                  highlightedPath: highlightedPath,
                                  onHoverPath: setHoveredPath)
                }
            }
            .padding(.vertical, 2)

            if tree.isTruncated {
                Label(L10n.t(.treeTruncated), systemImage: "info.circle")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if !tree.scanComplete {
                Label(L10n.t(.bundleScanIncomplete), systemImage: "exclamationmark.triangle")
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
    }

    private var mode: BundleTreeDisplayMode {
        BundleTreeDisplayMode(rawValue: modeRaw) ?? .tree
    }

    private var showsTreemap: Bool { mode != .tree }
    private var showsTree: Bool { mode != .treemap }

    private var sectionTitle: String {
        switch mode {
        case .treemap: return L10n.t(.treemapTitle)
        case .tree:    return L10n.t(.bundleTree)
        case .both:    return L10n.t(.treeModeBoth)
        }
    }

    private var subtitle: String {
        let size = ByteSize.string(tree.root.size)
        return "\(tree.totalFiles) \(L10n.t(.treeFileUnit)) · \(size)"
    }

    private func setHoveredPath(_ path: String?) {
        if highlightedPath != path { highlightedPath = path }
    }

    /// 紧贴标题的轻量操作：切换文件树 / 面积图显示方式，或隐藏整个分区。
    private var leadingActions: AnyView {
        AnyView(
            HStack(spacing: 7) {
                Menu {
                    ForEach(BundleTreeDisplayMode.allCases) { item in
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                modeRaw = item.rawValue
                            }
                        } label: {
                            Label(L10n.t(item.title),
                                  systemImage: mode == item ? "checkmark" : item.symbol)
                        }
                    }
                } label: {
                    HStack(spacing: 2) {
                        Image(systemName: mode.symbol)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 6, weight: .semibold))
                    }
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .font(.caption)
                .foregroundStyle(mode == .tree ? Color.secondary : Color.accentColor)
                .help(L10n.t(.treeModeHint))
                .accessibilityLabel(L10n.t(.treeModeHint))
                .accessibilityValue(L10n.t(mode.title))

                if mode == .treemap {
                    Image(systemName: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .help(L10n.t(.treemapColorHint))
                        .accessibilityLabel(L10n.t(.treemapColorHint))
                }

                Button(action: onHide) {
                    Image(systemName: "eye.slash")
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(.secondary)
                .help(L10n.t(.hideFileTree))
                .accessibilityLabel(L10n.t(.hideFileTree))
            }
        )
    }

    /// 标题栏右侧：展开常用 / 展开所有 / 全部折叠
    private var headerActions: AnyView {
        AnyView(
            HStack(spacing: 10) {
                Button(L10n.t(.treeExpandCommon)) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        expanded = Self.defaultExpanded(tree.root, allCommon: true)
                    }
                }
                .buttonStyle(.link)
                .font(.caption)
                Button(L10n.t(.treeExpandAll)) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        expanded = Self.expandableIDs(tree.root)
                    }
                }
                .buttonStyle(.link)
                .font(.caption)
                Button(L10n.t(.treeCollapseAll)) {
                    withAnimation(.easeInOut(duration: 0.15)) { expanded = [] }
                }
                .buttonStyle(.link)
                .font(.caption)
            }
        )
    }

    /// 默认展开：根 + Contents；「展开常用」再展开标准子目录。
    private static func defaultExpanded(_ root: BundleNode, allCommon: Bool = false) -> Set<String> {
        var set: Set<String> = [root.id]
        let commonRoles: Set<BundleRole> = [
            .contents, .macos, .resources, .frameworks, .sharedFrameworks,
            .plugins, .xpcServices, .helpers, .library, .codeSignature, .wrapper
        ]
        func walk(_ node: BundleNode) {
            if node.isDirectory, let role = node.role, commonRoles.contains(role) {
                if !allCommon && role != .contents { return }
                set.insert(node.id)
                for child in node.children { walk(child) }
            }
        }
        for child in root.children { walk(child) }
        return set
    }

    /// 所有可展开目录（用于「展开所有」）。
    private static func expandableIDs(_ root: BundleNode) -> Set<String> {
        var set: Set<String> = []
        func walk(_ node: BundleNode) {
            if node.isDirectory, !node.children.isEmpty {
                set.insert(node.id)
            }
            for child in node.children { walk(child) }
        }
        walk(root)
        return set
    }
}

// MARK: - 单行 / 递归子树

private struct BundleNodeRow: View {
    let node: BundleNode
    let depth: Int
    @Binding var expanded: Set<String>
    let totalSize: UInt64
    let bundleURL: URL
    let appIcon: NSImage?
    let highlightedPath: String?
    let onHoverPath: (String?) -> Void

    private var isExpanded: Bool { expanded.contains(node.id) }
    private var canExpand: Bool { node.isDirectory && !node.children.isEmpty }
    private var isRoot: Bool { node.path.isEmpty }
    private var isDirectlyHighlighted: Bool { highlightedPath == node.path }
    private var percentText: String? {
        guard node.isDirectory, totalSize > 0, node.size > 0 else { return nil }
        return String(format: "%.1f%%", Double(node.size) / Double(totalSize) * 100)
    }

    private var highlightFill: Color {
        isDirectlyHighlighted ? Color.accentColor.opacity(0.18) : .clear
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            row
                .padding(.vertical, 2)
                .padding(.horizontal, 5)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(highlightFill)
                )
                .padding(.leading, CGFloat(depth) * 16)
                .contentShape(Rectangle())
                .onHover { inside in
                    if inside {
                        onHoverPath(node.path)
                    } else if highlightedPath == node.path {
                        onHoverPath(nil)
                    }
                }
                .onTapGesture {
                    guard canExpand else { return }
                    withAnimation(.easeInOut(duration: 0.12)) { toggle() }
                }
            if isExpanded {
                ForEach(node.children) { child in
                    BundleNodeRow(node: child,
                                  depth: depth + 1,
                                  expanded: $expanded,
                                  totalSize: totalSize,
                                  bundleURL: bundleURL,
                                  appIcon: appIcon,
                                  highlightedPath: highlightedPath,
                                  onHoverPath: onHoverPath)
                }
            }
        }
    }

    private var row: some View {
        HStack(spacing: 7) {
            Image(systemName: "chevron.right")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(.tertiary)
                .rotationEffect(.degrees(isExpanded ? 90 : 0))
                .frame(width: 10)
                .opacity(canExpand ? 1 : 0)

            icon

            Text(displayName)
                .font(.system(.callout, weight: node.isDirectory ? .medium : .regular))
                .foregroundStyle(node.isOmitted ? Color.secondary : Color.primary)
                .lineLimit(1)
                .truncationMode(.middle)
                .help(fullPath)

            if let role = node.role, role != .bundleRoot,
               role.title.caseInsensitiveCompare(node.name) != .orderedSame {
                Text(role.title)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(Capsule().fill(.quaternary.opacity(0.45)))
                    .help("\(role.pattern)\n\(role.detail)")
                Image(systemName: "info.circle")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                    .help("\(role.pattern)\n\(role.detail)")
            }

            Spacer(minLength: 12)

            if !node.isOmitted {
                Text(sizeText)
                    .font(.system(size: 11))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .help(percentText.map { "\(sizeText) · \($0)" } ?? sizeText)
            }
        }
        .contextMenu {
            if !node.isOmitted {
                Button(L10n.t(.treeCopyPath)) {
                    copyToPasteboard(node.path.isEmpty ? node.name : node.path)
                }
                Button(L10n.t(.revealInFinder)) {
                    let url = node.path.isEmpty ? bundleURL : bundleURL.appendingPathComponent(node.path)
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
            }
        }
    }

    @ViewBuilder
    private var icon: some View {
        if isRoot, let appIcon {
            Image(nsImage: appIcon)
                .resizable()
                .interpolation(.high)
                .frame(width: 16, height: 16)
        } else {
            Image(systemName: iconName)
                .font(.system(size: 12))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
                .frame(width: 16)
        }
    }

    private var displayName: String {
        if node.isOmitted {
            return "\(L10n.t(.treeOmitted)) · \(node.fileCount)"
        }
        return node.name
    }

    private var iconName: String {
        if node.isOmitted { return "ellipsis.circle" }
        if let role = node.role { return role.symbol }
        if node.isDirectory { return "folder" }
        return "doc"
    }

    private var fullPath: String {
        node.path.isEmpty ? bundleURL.path : bundleURL.path + "/" + node.path
    }

    private var sizeText: String {
        ByteSize.string(node.size)
    }

    private func toggle() {
        if isExpanded {
            expanded.remove(node.id)
        } else {
            expanded.insert(node.id)
        }
    }
}
