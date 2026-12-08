import SwiftUI
import AppKit

// MARK: - 体积面积图（Treemap）

/// 文件树的按体积面积图：目录递归嵌套，每个叶子的面积与体积成正比。
/// 默认不渲染，由文件树标题旁的小按钮按需展开。
struct BundleTreemapView: View {
    let tree: BundleTree
    let bundleURL: URL
    @Binding var highlightedPath: String?

    @State private var chartWidth: CGFloat = 0
    @State private var chartHoverPath: String?

    private let chartHeight: CGFloat = 300

    var body: some View {
        let tiles = chartWidth > 1
            ? TreemapLayout.tiles(root: tree.root,
                                  in: CGSize(width: chartWidth, height: chartHeight))
            : []
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "square.grid.3x3.fill")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(L10n.t(.treemapTitle))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Image(systemName: "info.circle")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .help(L10n.t(.treemapColorHint))
                Spacer()
                Text(ByteSize.string(tree.root.size))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if tree.root.size == 0 {
                PlaceholderRow(text: L10n.t(.treemapNoData))
                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .center)
            } else {
                Canvas { context, _ in
                    TreemapRenderer.draw(tiles: tiles,
                                         highlightedPath: highlightedPath,
                                         context: &context)
                }
                .background(Color(nsColor: .textBackgroundColor).opacity(0.35))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(.quaternary, lineWidth: 1)
                )
                .contentShape(Rectangle())
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.width
                } action: { width in
                    if chartWidth != width { chartWidth = width }
                }
                .onContinuousHover(coordinateSpace: .local) { phase in
                    switch phase {
                    case .active(let point):
                        let path = tiles.last { $0.rect.contains(point) }?.path
                        chartHoverPath = path
                        if highlightedPath != path { highlightedPath = path }
                    case .ended:
                        // 只清除面积图自己设置的悬停；避免覆盖刚进入文件树的路径。
                        if highlightedPath == chartHoverPath { highlightedPath = nil }
                        chartHoverPath = nil
                    }
                }
                .onTapGesture {
                    guard let tile = displayTile(in: tiles) else { return }
                    reveal(tile)
                }
                .accessibilityElement()
                .accessibilityLabel(L10n.t(.treemapTitle))
                .accessibilityValue("\(L10n.t(.totalSize)): \(ByteSize.string(tree.root.size))")
                .frame(height: chartHeight)
            }

            footer(tiles: tiles)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.25)))
    }

    @ViewBuilder
    private func footer(tiles: [TreemapTile]) -> some View {
        if let tile = displayTile(in: tiles) {
            HStack(spacing: 5) {
                Image(systemName: tile.isDirectory ? "folder" : "doc")
                    .font(.caption2)
                Text(displayPath(for: tile))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(displayPath(for: tile))
                Spacer(minLength: 8)
                Text(percentage(tile))
                    .monospacedDigit()
                Text(ByteSize.string(tile.size))
                    .monospacedDigit()
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .frame(height: 16)
        } else {
            HStack(spacing: 5) {
                Image(systemName: "hand.point.up.left")
                    .font(.caption2)
                Text(L10n.t(.treemapHint))
                Spacer()
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .frame(height: 16)
        }
    }

    /// 悬停的可能是文件树里的深层文件，面积图中只显示到可见祖先。
    private func displayTile(in tiles: [TreemapTile]) -> TreemapTile? {
        guard let highlightedPath else { return nil }
        var candidate = highlightedPath
        while true {
            if let tile = tiles.last(where: { $0.path == candidate }) { return tile }
            if candidate.isEmpty { return nil }
            let parent = (candidate as NSString).deletingLastPathComponent
            if parent == candidate { return nil }
            candidate = parent
        }
    }

    private func percentage(_ tile: TreemapTile) -> String {
        let total = tree.root.size
        guard total > 0 else { return "—" }
        return String(format: "%.1f%%", Double(tile.size) / Double(total) * 100)
    }

    /// 折叠提示节点没有真实路径，展示 / 定位时回退到它所在的目录。
    private func resolvedPath(for tile: TreemapTile) -> String {
        tile.isOmitted ? (tile.path as NSString).deletingLastPathComponent : tile.path
    }

    private func displayPath(for tile: TreemapTile) -> String {
        let path = resolvedPath(for: tile)
        return path.isEmpty ? tree.root.name : path
    }

    private func reveal(_ tile: TreemapTile) {
        let path = resolvedPath(for: tile)
        let url = path.isEmpty ? bundleURL : bundleURL.appendingPathComponent(path)
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}

// MARK: - 布局

/// 面积图中的一个矩形节点。目录和文件都会生成，父节点先于子节点。
struct TreemapTile: Identifiable {
    let path: String
    let name: String
    let size: UInt64
    let rect: CGRect
    let depth: Int
    let isDirectory: Bool
    let isOmitted: Bool
    let colorIndex: Int
    /// 目录标题带的高度；0 表示该目录没有保留标题空间。
    let headerHeight: CGFloat

    var id: String { path.isEmpty ? "." : path }
}

enum TreemapLayout {
    /// 递归铺满整个区域。极小的矩形会被剪枝，避免深层无效绘制。
    static func tiles(root: BundleNode, in size: CGSize) -> [TreemapTile] {
        guard size.width >= 4, size.height >= 4, root.size > 0 else { return [] }

        var result: [TreemapTile] = []

        func visit(_ node: BundleNode, rect: CGRect, depth: Int, colorIndex: Int) {
            guard rect.width > 0.5, rect.height > 0.5 else { return }
            let children = node.isDirectory ? node.children.filter { $0.size > 0 } : []

            // 浅层目录保留一条标题带，避免名称被内部矩形完全盖住。
            let headerHeight: CGFloat
            if node.isDirectory, !children.isEmpty,
               depth >= 2, depth <= 4,
               rect.width >= 66, rect.height >= 54 {
                headerHeight = 13
            } else {
                headerHeight = 0
            }

            result.append(TreemapTile(
                path: node.path,
                name: node.name,
                size: node.size,
                rect: rect,
                depth: depth,
                isDirectory: node.isDirectory,
                isOmitted: node.isOmitted,
                colorIndex: colorIndex,
                headerHeight: headerHeight
            ))

            guard node.isDirectory, !children.isEmpty else { return }

            let sorted = children.sorted { left, right in
                if left.size != right.size { return left.size > right.size }
                return left.path < right.path
            }
            let inner = rect.insetBy(dx: 1, dy: 1)
            guard inner.width > 2, inner.height > 2 else { return }

            let content: CGRect
            if headerHeight > 0 {
                content = CGRect(x: inner.minX, y: inner.minY + headerHeight + 1,
                                 width: inner.width, height: inner.height - headerHeight - 1)
            } else {
                content = inner
            }
            guard content.width > 2, content.height > 2 else { return }

            let rects = SquarifiedTreemap.rects(
                for: sorted.map { CGFloat($0.size) },
                in: content
            )
            var usedColors = Set<Int>()
            for child in sorted {
                if let fixed = TreemapStyle.paletteIndex(for: child.role) {
                    usedColors.insert(fixed)
                }
            }
            for (index, child) in sorted.enumerated() {
                guard index < rects.count else { break }
                let childRect = rects[index].insetBy(dx: 0.5, dy: 0.5)
                guard childRect.width > 0.9, childRect.height > 0.9 else { continue }
                let childColor: Int
                if let fixed = TreemapStyle.paletteIndex(for: child.role) {
                    childColor = fixed
                } else if depth <= 1 {
                    var candidate = Int(stableHash(child.path) % UInt64(TreemapStyle.palette.count))
                    while usedColors.contains(candidate) {
                        candidate = (candidate + 1) % TreemapStyle.palette.count
                    }
                    usedColors.insert(candidate)
                    childColor = candidate
                } else {
                    childColor = colorIndex
                }
                visit(child, rect: childRect, depth: depth + 1, colorIndex: childColor)
            }
        }

        visit(root, rect: CGRect(origin: .zero, size: size), depth: 0, colorIndex: 0)
        return result
    }

    /// 稳定哈希：同一应用多次渲染时颜色保持一致。
    private static func stableHash(_ string: String) -> UInt64 {
        var hash: UInt64 = 14_695_981_039_346_656_037
        for byte in string.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1_099_511_628_211
        }
        return hash
    }
}

/// Squarified treemap：在剩余区域内逐行放置，尽量让矩形接近正方形。
enum SquarifiedTreemap {
    static func rects(for sizes: [CGFloat], in rect: CGRect) -> [CGRect] {
        guard !sizes.isEmpty else { return [] }
        let total = sizes.reduce(0, +)
        guard total > 0, rect.width > 0, rect.height > 0 else { return [] }

        let scale = rect.width * rect.height / total
        let areas = sizes.map { $0 * scale }
        var results = [CGRect](repeating: .zero, count: areas.count)
        var free = rect
        var index = 0

        while index < areas.count, free.width > 0.01, free.height > 0.01 {
            // 行沿剩余区域的较长边铺开，worst 里的 side 也必须取这条边。
            let side = max(free.width, free.height)
            var end = index + 1
            var rowArea = areas[index]
            if end < areas.count {
                var best = worst(areas[index..<end], total: rowArea, side: side)
                while end < areas.count {
                    let candidate = rowArea + areas[end]
                    let ratio = worst(areas[index...end], total: candidate, side: side)
                    if ratio <= best {
                        rowArea = candidate
                        best = ratio
                        end += 1
                    } else {
                        break
                    }
                }
            }

            let row = areas[index..<end]
            if free.width <= free.height {
                let stripWidth = min(free.width, rowArea / free.height)
                var y = free.minY
                for (offset, area) in row.enumerated() {
                    let height = stripWidth > 0 ? area / stripWidth : 0
                    results[index + offset] = CGRect(
                        x: free.minX, y: y,
                        width: stripWidth,
                        height: min(height, max(0, free.maxY - y))
                    )
                    y += height
                }
                free = CGRect(
                    x: free.minX + stripWidth, y: free.minY,
                    width: max(0, free.width - stripWidth), height: free.height
                )
            } else {
                let stripHeight = min(free.height, rowArea / free.width)
                var x = free.minX
                for (offset, area) in row.enumerated() {
                    let width = stripHeight > 0 ? area / stripHeight : 0
                    results[index + offset] = CGRect(
                        x: x, y: free.minY,
                        width: min(width, max(0, free.maxX - x)),
                        height: stripHeight
                    )
                    x += width
                }
                free = CGRect(
                    x: free.minX, y: free.minY + stripHeight,
                    width: free.width, height: max(0, free.height - stripHeight)
                )
            }
            index = end
        }
        return results
    }

    /// 行内最差长宽比，用于决定何时换行。
    private static func worst(_ areas: ArraySlice<CGFloat>, total: CGFloat, side: CGFloat) -> CGFloat {
        guard total > 0, side > 0,
              let maxArea = areas.max(), let minArea = areas.min(), minArea > 0 else {
            return .greatestFiniteMagnitude
        }
        let sideSquared = side * side
        return max(
            sideSquared * maxArea / (total * total),
            total * total / (sideSquared * minArea)
        )
    }
}

// MARK: - 绘制

enum TreemapStyle {
    /// 低饱和度的固定色板。已知结构类型有固定色相，其余顶层分支按路径取色并避免同层重复；
    /// 嵌套层沿用父分支色相，并逐级变浅。
    static let palette: [(hue: Double, saturation: Double, brightness: Double)] = [
        (0.58, 0.46, 0.74),   // 0 macOS / 可执行文件：蓝
        (0.08, 0.58, 0.84),   // 1 Resources：橙
        (0.34, 0.44, 0.66),   // 2 PlugIns / XPC / Helpers：绿
        (0.77, 0.40, 0.76),   // 3 Frameworks：紫
        (0.49, 0.40, 0.68),   // 4 _CodeSignature：青
        (0.90, 0.36, 0.80),   // 5 Wrapper：粉
        (0.12, 0.48, 0.82),   // 6 Library：金
        (0.63, 0.36, 0.72),   // 7 Contents / 其他：靛
        (0.00, 0.42, 0.76),   // 8 红
        (0.22, 0.38, 0.70)    // 9 橄榄
    ]

    /// 经典结构对应的固定色相。
    static func paletteIndex(for role: BundleRole?) -> Int? {
        switch role {
        case .macos, .executable:
            return 0
        case .resources:
            return 1
        case .plugins, .xpcServices, .helpers:
            return 2
        case .frameworks, .sharedFrameworks:
            return 3
        case .codeSignature, .codeResources:
            return 4
        case .wrapper:
            return 5
        case .library:
            return 6
        case .contents:
            return 7
        default:
            return nil
        }
    }

    static func fill(colorIndex: Int, depth: Int) -> Color {
        let base = palette[colorIndex % palette.count]
        let depthValue = Double(max(0, depth))
        let saturation = max(0.16, base.saturation - depthValue * 0.035)
        let brightness = min(0.96, base.brightness + depthValue * 0.02)
        return Color(hue: base.hue, saturation: saturation, brightness: brightness)
    }

    static let label = Color.black.opacity(0.78)
    static let secondaryLabel = Color.black.opacity(0.55)
}

enum TreemapRenderer {
    static func draw(tiles: [TreemapTile], highlightedPath: String?, context: inout GraphicsContext) {
        for tile in tiles {
            let rect = tile.rect
            guard rect.width > 0.5, rect.height > 0.5 else { continue }

            let path = Path(rect)
            context.fill(path, with: .color(TreemapStyle.fill(colorIndex: tile.colorIndex, depth: tile.depth)))
            context.stroke(
                path,
                with: .color(.black.opacity(tile.depth == 0 ? 0.08 : 0.22)),
                lineWidth: tile.depth <= 1 ? 0.6 : 0.4
            )
            if tile.headerHeight > 0 {
                var line = Path()
                line.move(to: CGPoint(x: rect.minX + 2, y: rect.minY + tile.headerHeight))
                line.addLine(to: CGPoint(x: rect.maxX - 2, y: rect.minY + tile.headerHeight))
                context.stroke(line, with: .color(.black.opacity(0.18)), lineWidth: 0.5)
            }
            drawLabel(tile, in: &context)
        }

        guard let highlightedPath else { return }
        let chain = highlightChain(for: highlightedPath)
        let directID = highlightedPath.isEmpty ? "." : highlightedPath
        for tile in tiles where chain.contains(tile.id) {
            let isDirect = tile.id == directID
            let inset: CGFloat = isDirect ? 0.8 : 0.5
            let path = Path(tile.rect.insetBy(dx: inset, dy: inset))
            // 白色描边作为底衬，让强调色在蓝色等相近色块上也能看清。
            if min(tile.rect.width, tile.rect.height) > 10 {
                context.stroke(path, with: .color(.white.opacity(0.9)),
                               lineWidth: isDirect ? 2.8 : 2.2)
            }
            if isDirect {
                context.fill(Path(tile.rect), with: .color(.white.opacity(0.10)))
                context.stroke(path, with: .color(.accentColor), lineWidth: 1.6)
            } else {
                context.stroke(path, with: .color(.accentColor.opacity(0.75)), lineWidth: 1)
            }
        }
    }

    /// 包含根节点在内的祖先链；用于同时高亮当前项与它所在的各层容器。
    private static func highlightChain(for path: String) -> Set<String> {
        var ids: Set<String> = ["."]
        guard !path.isEmpty else { return ids }
        var prefix = ""
        for component in path.split(separator: "/") {
            prefix = prefix.isEmpty ? String(component) : prefix + "/" + component
            ids.insert(prefix)
        }
        return ids
    }

    private static func drawLabel(_ tile: TreemapTile, in context: inout GraphicsContext) {
        let rect = tile.rect
        guard rect.width >= 36, rect.height >= 14 else { return }

        var labelContext = context
        labelContext.clip(to: Path(rect.insetBy(dx: 1, dy: 1)))

        if tile.headerHeight > 0 {
            let showsSize = rect.width > 150
            let nameWidth = rect.width - (showsSize ? 96 : 12)
            let name = shortened(tile.name, width: nameWidth, fontSize: 9.5)
            guard !name.isEmpty else { return }
            labelContext.draw(
                Text(name)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(TreemapStyle.label),
                at: CGPoint(x: rect.minX + 4, y: rect.minY + 2.5),
                anchor: .topLeading
            )
            if showsSize {
                labelContext.draw(
                    Text(ByteSize.string(tile.size))
                        .font(.system(size: 8))
                        .foregroundStyle(TreemapStyle.secondaryLabel),
                    at: CGPoint(x: rect.maxX - 4, y: rect.minY + 3),
                    anchor: .topTrailing
                )
            }
            return
        }

        let fontSize: CGFloat = rect.width > 96 && rect.height > 30 ? 10 : 9
        let name = shortened(tile.name, width: rect.width, fontSize: fontSize)
        guard !name.isEmpty else { return }
        labelContext.draw(
            Text(name)
                .font(.system(size: fontSize, weight: .medium))
                .foregroundStyle(TreemapStyle.label),
            at: CGPoint(x: rect.minX + 3, y: rect.minY + 2),
            anchor: .topLeading
        )

        if rect.width > 64, rect.height > 27 {
            let size = ByteSize.string(tile.size)
            labelContext.draw(
                Text(size)
                    .font(.system(size: 8))
                    .foregroundStyle(TreemapStyle.secondaryLabel),
                at: CGPoint(x: rect.minX + 3, y: rect.minY + 2 + fontSize + 2),
                anchor: .topLeading
            )
        }
    }

    private static func shortened(_ name: String, width: CGFloat, fontSize: CGFloat) -> String {
        guard !name.isEmpty else { return "" }
        let maxCharacters = max(1, Int((width - 6) / (fontSize * 0.62)))
        guard name.count > maxCharacters else { return name }
        guard maxCharacters > 1 else { return "…" }
        return String(name.prefix(maxCharacters - 1)) + "…"
    }
}
