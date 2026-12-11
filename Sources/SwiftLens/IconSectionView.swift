import SwiftUI
import AppKit

/// 「图标」分区：展示图标预览、来源、解析出的尺寸资源，并对照 macOS 标准图标尺寸。
struct IconSectionView: View {
    let icon: NSImage?
    let inspection: IconInspection
    @State private var selectedPixels: Int

    init(icon: NSImage?, inspection: IconInspection, initialPixels: Int? = nil) {
        self.icon = icon
        self.inspection = inspection
        let fallback = inspection.standardSizes.last(where: { $0.isPresent })?.pixels
            ?? IconInspection.standardPixels.last?.pixels
            ?? 1024
        _selectedPixels = State(initialValue: initialPixels ?? fallback)
    }

    var body: some View {
        SectionView(L10n.t(.iconTitle), subtitle: subtitle) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 16) {
                    preview
                    VStack(alignment: .leading, spacing: 5) {
                        factRow(L10n.t(.iconSource), L10n.t(inspection.kind.title))
                        if let path = inspection.relativePath {
                            factRow(L10n.t(.iconFileLabel), path, reveal: inspection.fileURL)
                        } else if let car = inspection.assetCatalogRelativePath {
                            factRow(L10n.t(.iconFileLabel), car, reveal: inspection.assetCatalogURL)
                        } else {
                            factRow(L10n.t(.iconFileLabel), "—")
                        }
                        if let size = inspection.fileSize {
                            factRow(L10n.t(.iconFileSizeLabel), ByteSize.string(size))
                        }
                        factRow(L10n.t(.iconMaxSizeLabel), largestSizeText)
                        factRow(L10n.t(.iconAlphaLabel), alphaText)
                        if let color = inspection.colorSpace {
                            factRow(L10n.t(.iconColorSpaceLabel), color)
                        }
                    }
                    Spacer(minLength: 8)
                }

                if !inspection.declaredIcons.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.t(.iconDeclaredLabel))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        ForEach(inspection.declaredIcons) { item in
                            HStack(spacing: 6) {
                                Text(item.key)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                Text(item.value)
                                    .font(.system(size: 10, design: .monospaced))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                    .help(item.resolvedRelativePath ?? item.value)
                                if item.isAssetName {
                                    if inspection.hasAssetCatalog {
                                        Text("Assets.car")
                                            .font(.system(size: 9))
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Text("—")
                                            .font(.system(size: 9))
                                            .foregroundStyle(.tertiary)
                                    }
                                } else if item.exists {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 9))
                                        .foregroundStyle(.green)
                                } else {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.system(size: 9))
                                        .foregroundStyle(.orange)
                                        .help(L10n.t(.iconDeclaredFileMissing))
                                }
                            }
                        }
                    }
                }

                Divider().opacity(0.4)

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "grid")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .padding(.top, 1)
                    Text(L10n.t(.iconRecommendedSummary))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.2)))

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(L10n.t(.iconStandardSizes))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        if inspection.canEnumerateSizes {
                            HStack(spacing: 4) {
                                if inspection.hasAssetCatalog {
                                    Text("Assets.car")
                                        .font(.system(size: 9, design: .monospaced))
                                        .foregroundStyle(.tertiary)
                                        .help(L10n.t(.iconAssetCatalogMixedNote))
                                }
                                Text(verbatim: "\(inspection.providedSizeCount) / \(IconInspection.standardPixels.count)")
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(inspection.providedSizeCount == IconInspection.standardPixels.count
                                                     ? Color.green : Color.secondary)
                            }
                        } else {
                            Text(L10n.t(.iconSizeUnknown))
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)],
                              alignment: .leading, spacing: 8) {
                        ForEach(inspection.standardSizes) { size in
                            standardSizeCard(size)
                        }
                    }
                    Text(L10n.t(.iconStandardNote))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    selectedSizePreview
                }

                if !inspection.representations.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.t(.iconResources))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 112), spacing: 8)],
                                  alignment: .leading, spacing: 8) {
                            ForEach(inspection.representations) { rep in
                                representationChip(rep)
                            }
                        }
                    }
                } else if inspection.canEnumerateSizes {
                    Text(L10n.t(.iconNoResources))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                if inspection.kind == .assetCatalog {
                    note(L10n.t(.iconAssetCatalogNote), symbol: "shippingbox")
                } else if inspection.kind == .system {
                    note(L10n.t(.iconFallbackNote), symbol: "questionmark.square.dashed")
                }
                if inspection.hasAssetCatalog, inspection.kind != .assetCatalog {
                    note(L10n.t(.iconAssetCatalogMixedNote), symbol: "shippingbox")
                }
            }
        }
    }

    private var subtitle: String {
        let kind = L10n.t(inspection.kind.title)
        if let largest = inspection.largestPixelSize {
            return "\(kind) · \(largest) px"
        }
        return kind
    }

    private var largestSizeText: String {
        guard let largest = inspection.largestPixelSize else { return "—" }
        return "\(largest) × \(largest) px"
    }

    private var alphaText: String {
        switch inspection.hasAlpha {
        case true?:  return L10n.t(.iconAlphaYes)
        case false?: return L10n.t(.iconAlphaNo)
        case nil:    return L10n.t(.iconAlphaUnknown)
        }
    }

    private var preview: some View {
        Button {
            if let url = previewRevealURL {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        } label: {
            ZStack {
                IconCheckerboard()
                if let icon {
                    Image(nsImage: icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 78, height: 78)
                } else {
                    Image(systemName: "app")
                        .font(.system(size: 44))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 104, height: 104)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(.quaternary.opacity(0.7), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .help(previewRevealURL == nil ? L10n.t(.iconFallbackNote) : L10n.t(.iconPreviewHelp))
        .accessibilityLabel(L10n.t(.iconTitle))
    }

    private var previewRevealURL: URL? {
        inspection.fileURL ?? inspection.assetCatalogURL
    }

    @ViewBuilder
    private func factRow(_ label: String, _ value: String, reveal: URL? = nil) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 64, alignment: .leading)
            Text(value.isEmpty ? "—" : value)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
                .lineLimit(1)
                .truncationMode(.middle)
                .help(value)
            if let reveal {
                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([reveal])
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(L10n.t(.revealInFinder))
            }
        }
    }

    private func standardSizeCard(_ size: IconInspection.StandardSize) -> some View {
        let selected = selectedPixels == size.pixels
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                selectedPixels = size.pixels
            }
        } label: {
            standardSizeCardBody(size, selected: selected)
        }
        .buttonStyle(.plain)
        .help(L10n.t(.iconPreviewHint))
        .accessibilityLabel(Text(verbatim: "\(size.pixels) px"))
        .accessibilityHint(L10n.t(.iconPreviewHint))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func standardSizeCardBody(_ size: IconInspection.StandardSize,
                                      selected: Bool) -> some View {
        let usages = size.usage.components(separatedBy: " · ")
        let symbol: String
        let color: Color
        switch size.status {
        case .present:
            symbol = "checkmark.circle.fill"
            color = .green
        case .missing:
            symbol = "minus.circle"
            color = .secondary
        case .unknown:
            symbol = "questionmark.circle"
            color = .secondary.opacity(0.6)
        }
        let help: String
        switch size.status {
        case .present:
            help = L10n.t(.iconSizePresentHelp)
        case .missing:
            help = L10n.t(.iconSizeMissingHelp)
        case .unknown:
            help = L10n.t(.iconSizeUnknownHelp)
        }
        return HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: "\(size.pixels) px")
                    .font(.system(size: 11, design: .monospaced).weight(.medium))
                ForEach(usages, id: \.self) { usage in
                    Text(verbatim: usage)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 2)
            Image(systemName: symbol)
                .font(.system(size: 10))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .frame(height: 50, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(selected
                      ? AnyShapeStyle(Color.accentColor.opacity(0.14))
                      : AnyShapeStyle(.quaternary.opacity(0.32)))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(selected
                              ? AnyShapeStyle(Color.accentColor.opacity(0.9))
                              : AnyShapeStyle(.quaternary.opacity(0.45)),
                              lineWidth: selected ? 1.4 : 0.5)
        )
        .help(help)
    }

    // MARK: 选中尺寸的对比预览

    private enum SizeMatch {
        case exact, upscaled, downscaled, unknown
    }

    private var selectedStandardSize: IconInspection.StandardSize? {
        inspection.standardSizes.first { $0.pixels == selectedPixels }
    }

    /// Apple 的经典 macOS 图标网格：1024 画布内 824 的主体，四周 100 px 透明边距。
    private enum RecommendedGrid {
        static let canvas: CGFloat = 1024
        static let body: CGFloat = 824
        static let margin: CGFloat = 100
        static let cornerRadius: CGFloat = 185.4

        static var bodyRatio: CGFloat { body / canvas }
        static var cornerRatio: CGFloat { cornerRadius / body }
    }

    private var recommendedBodyPixels: Int {
        Int((CGFloat(selectedPixels) * RecommendedGrid.bodyRatio).rounded())
    }

    private func nearestRepresentation(for target: Int) -> IconInspection.Representation? {
        let reps = inspection.representations
        guard !reps.isEmpty else { return nil }
        if let exact = reps.first(where: { max($0.pixelWidth, $0.pixelHeight) == target }) {
            return exact
        }
        return reps.min { a, b in
            let pa = max(a.pixelWidth, a.pixelHeight)
            let pb = max(b.pixelWidth, b.pixelHeight)
            let da = abs(log2(Double(pa) / Double(target)))
            let db = abs(log2(Double(pb) / Double(target)))
            if da == db { return pa > pb }
            return da < db
        }
    }

    private var selectedMatch: SizeMatch {
        guard let size = selectedStandardSize else { return .unknown }
        // 有 Assets.car 或系统渲染兜底时，无法确认该尺寸实际由谁提供。
        guard size.status != .unknown,
              let rep = nearestRepresentation(for: size.pixels) else { return .unknown }
        let pixels = max(rep.pixelWidth, rep.pixelHeight)
        if pixels == size.pixels { return .exact }
        return pixels < size.pixels ? .upscaled : .downscaled
    }

    private var selectedSourceText: String {
        if selectedMatch != .unknown,
           let rep = nearestRepresentation(for: selectedPixels) {
            return "\(rep.type) · \(max(rep.pixelWidth, rep.pixelHeight)) px"
        }
        if let largest = inspection.representations.max(by: {
            max($0.pixelWidth, $0.pixelHeight) < max($1.pixelWidth, $1.pixelHeight)
        }) {
            return "\(largest.type) · \(max(largest.pixelWidth, largest.pixelHeight)) px"
        }
        switch inspection.kind {
        case .system:       return L10n.t(.iconKindSystem)
        case .assetCatalog: return L10n.t(.iconKindAssetCatalog)
        default:            return L10n.t(.iconPreviewNoSource)
        }
    }

    private var selectedMatchText: String {
        switch selectedMatch {
        case .exact:      return L10n.t(.iconPreviewExact)
        case .upscaled:   return L10n.t(.iconPreviewUpscaled)
        case .downscaled: return L10n.t(.iconPreviewDownscaled)
        case .unknown:    return L10n.t(.iconPreviewUnknown)
        }
    }

    private var selectedMatchSymbol: String {
        switch selectedMatch {
        case .exact:      return "checkmark.circle.fill"
        case .upscaled:   return "arrow.up.right.circle"
        case .downscaled: return "arrow.down.right.circle"
        case .unknown:    return "questionmark.circle"
        }
    }

    private var selectedMatchColor: Color {
        switch selectedMatch {
        case .exact:      return .green
        case .upscaled:   return .orange
        case .downscaled: return .secondary
        case .unknown:    return .secondary.opacity(0.7)
        }
    }

    private var selectedSizePreview: some View {
        HStack(alignment: .top, spacing: 16) {
            sizePreviewCanvas(target: selectedPixels)
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(L10n.t(.iconPreviewTitle))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(verbatim: "\(selectedPixels) px")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                factRow(L10n.t(.iconPreviewSourceLabel), selectedSourceText)
                factRow(L10n.t(.iconPreviewTargetLabel), "\(selectedPixels) px")
                factRow(L10n.t(.iconPreviewBodyLabel), "≈ \(recommendedBodyPixels) px")
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Image(systemName: selectedMatchSymbol)
                        .font(.system(size: 10))
                        .foregroundStyle(selectedMatchColor)
                    Text(selectedMatchText)
                        .font(.caption2)
                        .foregroundStyle(selectedMatchColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 1)
                Text(L10n.t(.iconPreviewDashedNote))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.22)))
    }

    private func sizePreviewCanvas(target: Int) -> some View {
        let available: CGFloat = 144
        let bodySide = available * RecommendedGrid.bodyRatio
        let iconSide: CGFloat = {
            guard selectedMatch != .unknown,
                  let rep = nearestRepresentation(for: target) else { return available }
            let pixels = max(rep.pixelWidth, rep.pixelHeight)
            guard pixels > 0, pixels < target else { return available }
            return available * CGFloat(pixels) / CGFloat(target)
        }()

        return ZStack {
            IconCheckerboard()
            if let icon {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: iconSide, height: iconSide)
            } else {
                Image(systemName: "app")
                    .font(.system(size: 54))
                    .foregroundStyle(.secondary)
            }
            // 外框是画布边界；虚线圆角框才是 macOS 推荐的 824 / 1024 图标主体。
            Rectangle()
                .strokeBorder(.quaternary.opacity(0.55), lineWidth: 0.5)
                .frame(width: available, height: available)
            RoundedRectangle(cornerRadius: bodySide * RecommendedGrid.cornerRatio,
                             style: .continuous)
                .strokeBorder(Color.accentColor.opacity(0.9),
                              style: StrokeStyle(lineWidth: 1.2, dash: [5, 3]))
                .frame(width: bodySide, height: bodySide)
        }
        .frame(width: 176, height: 176)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(.quaternary.opacity(0.5), lineWidth: 0.5)
        )
    }

    private func representationChip(_ rep: IconInspection.Representation) -> some View {
        HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(rep.type)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    if rep.isPNG {
                        Text("PNG")
                            .font(.system(size: 8))
                            .foregroundStyle(.secondary)
                    }
                }
                Text(verbatim: rep.pixelWidth == rep.pixelHeight
                     ? "\(rep.pixelWidth) px"
                     : "\(rep.pixelWidth) × \(rep.pixelHeight)")
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 2)
            if let bytes = rep.byteCount {
                Text(ByteSize.string(UInt64(bytes)))
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.22)))
    }

    private func note(_ text: String, symbol: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: symbol)
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }

}

/// 图标预览背后的透明棋盘格。
private struct IconCheckerboard: View {
    var cell: CGFloat = 7

    var body: some View {
        Canvas { context, size in
            let columns = Int(ceil(size.width / cell))
            let rows = Int(ceil(size.height / cell))
            for row in 0..<rows {
                for column in 0..<columns where (row + column).isMultiple(of: 2) {
                    let rect = CGRect(x: CGFloat(column) * cell,
                                      y: CGFloat(row) * cell,
                                      width: cell, height: cell)
                    context.fill(Path(rect), with: .color(.gray.opacity(0.14)))
                }
            }
        }
        .background(Color(nsColor: .textBackgroundColor).opacity(0.55))
    }
}
