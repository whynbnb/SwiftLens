import Foundation
import AppKit

/// 图标检视：定位 .app 使用的图标文件，解析 ICNS 内部各尺寸，并与 macOS 标准图标尺寸对照。
struct IconInspection {
    enum Kind: String {
        case icns, png, jpeg, tiff, gif, assetCatalog, system, unknown

        var title: L10n.Key {
            switch self {
            case .icns:         return .iconKindICNS
            case .png:          return .iconKindPNG
            case .jpeg:         return .iconKindJPEG
            case .tiff:         return .iconKindTIFF
            case .gif:          return .iconKindGIF
            case .assetCatalog: return .iconKindAssetCatalog
            case .system:       return .iconKindSystem
            case .unknown:      return .iconKindUnknown
            }
        }
    }

    /// ICNS 中的一块图像资源，或从 NSImage 读到的位图表示。
    struct Representation: Identifiable {
        let id: Int
        /// ICNS 类型码（ic07、ic09…）或 PNG / Image。
        let type: String
        let pixelWidth: Int
        let pixelHeight: Int
        let byteCount: Int?
        let isPNG: Bool
    }

    /// Info.plist 中声明的图标键。
    struct DeclaredIcon: Identifiable {
        let id: Int
        let key: String
        let value: String
        let resolvedRelativePath: String?
        let exists: Bool
        /// CFBundleIconName 指向资产目录里的名称，而不是独立文件。
        let isAssetName: Bool
    }

    /// macOS 标准图标尺寸中的一行（按像素尺寸去重）。
    struct StandardSize: Identifiable {
        enum Status { case present, missing, unknown }

        let pixels: Int
        /// 对应的 pt / 倍率组合，例如「16 pt @2x · 32 pt @1x」。
        let usage: String
        let status: Status
        let sources: [String]

        var id: Int { pixels }
        var isPresent: Bool { status == .present }

        /// JSON 导出使用的稳定英文标识。
        var statusName: String {
            switch status {
            case .present: return "present"
            case .missing: return "missing"
            case .unknown: return "unknown"
            }
        }
    }

    let kind: Kind
    let fileURL: URL?
    let relativePath: String?
    let fileSize: UInt64?
    let pixelWidth: Int?
    let pixelHeight: Int?
    let hasAlpha: Bool?
    let colorSpace: String?
    let representations: [Representation]
    let declaredIcons: [DeclaredIcon]
    let standardSizes: [StandardSize]
    let hasAssetCatalog: Bool
    let assetCatalogURL: URL?
    let assetCatalogRelativePath: String?

    var largestPixelSize: Int? {
        representations.map { max($0.pixelWidth, $0.pixelHeight) }.max()
    }

    var canEnumerateSizes: Bool {
        kind != .assetCatalog && kind != .system && !representations.isEmpty
    }

    var providedSizeCount: Int {
        standardSizes.filter(\.isPresent).count
    }

    // MARK: 标准尺寸

    /// 当前 macOS 应用图标实际需要准备的像素尺寸（标准 icns / Asset Catalog 集合）。
    /// 相同的像素尺寸会同时服务于多个 pt / 倍率组合，所以这里按像素去重展示。
    static let standardPixels: [(pixels: Int, usage: String)] = [
        (16,   "16 pt @1x"),
        (32,   "16 pt @2x · 32 pt @1x"),
        (64,   "32 pt @2x"),
        (128,  "128 pt @1x"),
        (256,  "128 pt @2x · 256 pt @1x"),
        (512,  "256 pt @2x · 512 pt @1x"),
        (1024, "512 pt @2x")
    ]

    // MARK: 检视入口

    static func inspect(bundleURL: URL,
                        iconURL: URL?,
                        icon: NSImage?,
                        declared: [(key: String, value: String)]) -> IconInspection {
        let data = iconURL.flatMap { try? Data(contentsOf: $0, options: .mappedIfSafe) } ?? Data()
        let ext = iconURL?.pathExtension.lowercased() ?? ""
        let detectedKind = data.isEmpty ? kind(forExtension: ext) : kind(for: data, extension: ext)
        let assetCatalog = locateAssetCatalog(in: bundleURL)

        var reps: [Representation] = []
        if detectedKind == .icns, !data.isEmpty {
            reps = parseICNS(data)
        }
        // 若 ICNS 解析不完整，用 NSImage 的位图表示补足；独立 PNG 也走这里。
        // 系统兜底图标或 Assets.car 没有独立文件，其渲染尺寸不代表原始资源，不列入图标资源。
        if iconURL != nil,
           let image = icon ?? iconURL.flatMap(NSImage.init(contentsOf:)) {
            let imageReps = representations(from: image,
                                            label: detectedKind == .icns ? "NSImage"
                                                  : (ext.isEmpty ? "Image" : ext.uppercased()))
            for rep in imageReps where !reps.contains(where: {
                $0.pixelWidth == rep.pixelWidth && $0.pixelHeight == rep.pixelHeight
            }) {
                reps.append(rep)
            }
        }
        reps.sort {
            ($0.pixelWidth, $0.pixelHeight, $0.type) > ($1.pixelWidth, $1.pixelHeight, $1.type)
        }
        reps = reps.enumerated().map { index, rep in
            Representation(id: index, type: rep.type,
                           pixelWidth: rep.pixelWidth, pixelHeight: rep.pixelHeight,
                           byteCount: rep.byteCount, isPNG: rep.isPNG)
        }

        let finalKind: Kind
        if iconURL != nil {
            finalKind = detectedKind
        } else if assetCatalog != nil {
            finalKind = .assetCatalog
        } else {
            finalKind = .system
        }

        let fileSize = iconURL.flatMap { try? FileManager.default.attributesOfItem(atPath: $0.path) }
            .flatMap { ($0[.size] as? NSNumber)?.uint64Value }
        let bestBitmap = icon?.representations
            .compactMap { $0 as? NSBitmapImageRep }
            .max { ($0.pixelsWide * $0.pixelsHigh) < ($1.pixelsWide * $1.pixelsHigh) }

        let sizes = standardPixels.map { entry -> StandardSize in
            let sources = reps
                .filter { $0.pixelWidth == entry.pixels && $0.pixelHeight == entry.pixels }
                .map(\.type)
            let status: StandardSize.Status
            if finalKind == .assetCatalog || finalKind == .system {
                status = .unknown
            } else if sources.isEmpty, assetCatalog != nil {
                // ICNS 里没有，但可能由同 bundle 的 Assets.car 提供；无法逐尺寸确认。
                status = .unknown
            } else {
                status = sources.isEmpty ? .missing : .present
            }
            return StandardSize(pixels: entry.pixels, usage: entry.usage,
                                status: status, sources: sources)
        }

        return IconInspection(
            kind: finalKind,
            fileURL: iconURL,
            relativePath: iconURL.map { relativePath(of: $0, in: bundleURL) },
            fileSize: fileSize,
            pixelWidth: bestBitmap?.pixelsWide ?? reps.first?.pixelWidth,
            pixelHeight: bestBitmap?.pixelsHigh ?? reps.first?.pixelHeight,
            hasAlpha: bestBitmap?.hasAlpha,
            colorSpace: bestBitmap?.colorSpace.localizedName,
            representations: reps,
            declaredIcons: declaredIcons(declared, bundleURL: bundleURL),
            standardSizes: sizes,
            hasAssetCatalog: assetCatalog != nil,
            assetCatalogURL: assetCatalog,
            assetCatalogRelativePath: assetCatalog.map { relativePath(of: $0, in: bundleURL) }
        )
    }

    // MARK: ICNS

    private static let nominalSizes: [String: Int] = [
        "icp4": 16, "icp5": 32, "icp6": 64,
        "ic04": 16, "ic05": 32,
        "ic07": 128, "ic08": 256, "ic09": 512, "ic10": 1024,
        "ic11": 32, "ic12": 64, "ic13": 256, "ic14": 512,
        // 旧式未压缩块
        "ICN#": 32, "icn#": 32, "icl4": 32, "icl8": 32,
        "ICS#": 16, "ics#": 16, "ics4": 16, "ics8": 16,
        "ICH#": 48, "ich#": 48, "ich4": 48, "ich8": 48,
        "is32": 16, "s8mk": 16,
        "il32": 32, "l8mk": 32,
        "ih32": 48, "h8mk": 48,
        "it32": 128, "t8mk": 128,
        "icsb": 18, "icsB": 36,
        "sb24": 24, "SB24": 24
    ]

    private static func parseICNS(_ data: Data) -> [Representation] {
        guard data.count >= 8,
              String(data: data.prefix(4), encoding: .ascii) == "icns" else { return [] }
        let declaredTotal = Int(readUInt32(data, at: 4))
        let end = min(declaredTotal > 0 ? declaredTotal : data.count, data.count)
        var offset = 8
        var out: [Representation] = []
        var index = 0

        while offset + 8 <= end {
            guard let type = String(data: data[offset..<offset + 4], encoding: .ascii) else { break }
            let length = Int(readUInt32(data, at: offset + 4))
            guard length >= 8, offset + length <= end else { break }
            let payload = data.subdata(in: offset + 8..<offset + length)
            offset += length

            // TOC、版本、名称等非图像块不展示。
            guard type != "TOC ", type != "icnV", nominalSizes[type] != nil else { continue }

            var width = 0
            var height = 0
            var png = false
            if payload.starts(with: [0x89, 0x50, 0x4E, 0x47]) {
                png = true
                if let bitmap = NSBitmapImageRep(data: payload) {
                    width = bitmap.pixelsWide
                    height = bitmap.pixelsHigh
                }
            }
            if width == 0, let nominal = nominalSizes[type] {
                width = nominal
                height = nominal
            }
            guard width > 0, height > 0 else { continue }

            out.append(Representation(id: index, type: type,
                                      pixelWidth: width, pixelHeight: height,
                                      byteCount: length, isPNG: png))
            index += 1
        }
        return out
    }

    private static func readUInt32(_ data: Data, at offset: Int) -> UInt32 {
        guard offset + 4 <= data.count else { return 0 }
        let base = data.startIndex + offset
        return UInt32(data[base]) << 24
            | UInt32(data[base + 1]) << 16
            | UInt32(data[base + 2]) << 8
            | UInt32(data[base + 3])
    }

    // MARK: NSImage

    private static func representations(from image: NSImage, label: String) -> [Representation] {
        image.representations.enumerated().compactMap { index, item in
            let width = item.pixelsWide
            let height = item.pixelsHigh
            guard width > 0, height > 0 else { return nil }
            return Representation(id: index, type: label,
                                  pixelWidth: width, pixelHeight: height,
                                  byteCount: nil, isPNG: false)
        }
    }

    // MARK: 文件 / 声明

    private static func kind(for data: Data, extension ext: String) -> Kind {
        if data.starts(with: [0x69, 0x63, 0x6E, 0x73]) { return .icns }              // icns
        if data.starts(with: [0x89, 0x50, 0x4E, 0x47]) { return .png }               // PNG
        if data.starts(with: [0xFF, 0xD8, 0xFF]) { return .jpeg }                    // JPEG
        if data.starts(with: [0x47, 0x49, 0x46, 0x38]) { return .gif }               // GIF
        if data.starts(with: [0x49, 0x49, 0x2A, 0x00])
            || data.starts(with: [0x4D, 0x4D, 0x00, 0x2A]) { return .tiff }          // TIFF
        return kind(forExtension: ext)
    }

    private static func kind(forExtension ext: String) -> Kind {
        switch ext {
        case "icns":          return .icns
        case "png":           return .png
        case "jpg", "jpeg":   return .jpeg
        case "tif", "tiff":   return .tiff
        case "gif":           return .gif
        default:              return .unknown
        }
    }

    private static func declaredIcons(_ declared: [(key: String, value: String)],
                                      bundleURL: URL) -> [DeclaredIcon] {
        var seen = Set<String>()
        var out: [DeclaredIcon] = []
        let resources = bundleURL.appendingPathComponent("Contents/Resources", isDirectory: true)

        for (key, value) in declared {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, seen.insert("\(key)=\(trimmed)").inserted else { continue }
            let isAssetName = key == "CFBundleIconName"
            var resolved: URL?
            if !isAssetName, !trimmed.contains("/") {
                var candidates = [
                    resources.appendingPathComponent(trimmed),
                    bundleURL.appendingPathComponent(trimmed)
                ]
                if !trimmed.contains(".") {
                    candidates.append(resources.appendingPathComponent("\(trimmed).icns"))
                    candidates.append(resources.appendingPathComponent("\(trimmed).png"))
                }
                resolved = candidates.first { FileManager.default.fileExists(atPath: $0.path) }
            }
            out.append(DeclaredIcon(
                id: out.count,
                key: key,
                value: trimmed,
                resolvedRelativePath: resolved.map { relativePath(of: $0, in: bundleURL) },
                exists: resolved != nil,
                isAssetName: isAssetName
            ))
        }
        return out
    }

    private static func locateAssetCatalog(in bundleURL: URL) -> URL? {
        let direct = [
            bundleURL.appendingPathComponent("Contents/Resources/Assets.car"),
            bundleURL.appendingPathComponent("Resources/Assets.car")
        ]
        if let found = direct.first(where: { FileManager.default.fileExists(atPath: $0.path) }) {
            return found
        }
        // iOS Wrapper 布局
        let wrapper = bundleURL.appendingPathComponent("Wrapper", isDirectory: true)
        if let apps = try? FileManager.default.contentsOfDirectory(atPath: wrapper.path) {
            for app in apps.sorted() where app.hasSuffix(".app") {
                let car = wrapper.appendingPathComponent(app).appendingPathComponent("Assets.car")
                if FileManager.default.fileExists(atPath: car.path) { return car }
                let resourcesCar = wrapper.appendingPathComponent(app)
                    .appendingPathComponent("Contents/Resources/Assets.car")
                if FileManager.default.fileExists(atPath: resourcesCar.path) { return resourcesCar }
            }
        }
        return nil
    }

    private static func relativePath(of url: URL, in bundleURL: URL) -> String {
        let root = bundleURL.standardizedFileURL.path
        let path = url.standardizedFileURL.path
        if path == root { return url.lastPathComponent }
        if path.hasPrefix(root + "/") { return String(path.dropFirst(root.count + 1)) }
        return path
    }
}
