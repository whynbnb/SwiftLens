import Foundation
import MachO

enum ArchitectureReader {
    struct ArchInfo: Codable {
        let name: String
        let cpuType: String
        let cpuTypeValue: Int32
        let cpuSubtype: Int32
        let bits: Int
        let fileSize: UInt64
        let offsetInFat: UInt64
        let builds: [BuildInfo]
        let uuid: UUID?

        var minOSVersion: String? { builds.first?.minOS }
        var sdkVersion: String? { builds.first?.sdk }
        var platforms: [String] { builds.map(\.platform) }
    }

    struct BuildInfo: Codable {
        let platform: String
        let minOS: String?
        let sdk: String?
    }

    struct Slice {
        let architecture: ArchInfo
        let libraries: [Library]
        let rpaths: [String]
    }

    struct Library {
        let path: String
        let command: UInt32
        let currentVersion: String?
        let compatibilityVersion: String?
    }

    static func maxMinOSVersion(_ archs: [ArchInfo]) -> String? {
        let builds = archs.flatMap(\.builds)
        let nativeBuilds = builds.filter { $0.platform == "macOS" }
        let platforms = Set(builds.map(\.platform))
        let relevant = !nativeBuilds.isEmpty ? nativeBuilds : platforms.count == 1 ? builds : []
        return relevant.compactMap(\.minOS).max { versionTuple($0) < versionTuple($1) }
    }

    private static func versionTuple(_ version: String) -> (Int, Int, Int) {
        let parts = version.split(separator: ".").compactMap { Int($0) } + [0, 0]
        return (parts[0], parts[1], parts[2])
    }

    static func readExecutable(at url: URL) -> [ArchInfo] {
        readSlices(at: url, includeDependencies: false).map(\.architecture)
    }

    static func archNames(at url: URL) -> [String] { readExecutable(at: url).map(\.name) }

    static func readSlices(at url: URL, includeDependencies: Bool = true) -> [Slice] {
        guard let data = try? Data(contentsOf: url, options: .alwaysMapped), data.count >= 4 else { return [] }
        let magic = UInt32(data.number(at: 0, width: 4, littleEndian: false))
        let isFat64 = magic == FAT_MAGIC_64 || magic == FAT_CIGAM_64
        let isFat = isFat64 || magic == FAT_MAGIC || magic == FAT_CIGAM
        if !isFat {
            return parseSlice(data, range: 0..<data.count, includeDependencies: includeDependencies).map { [$0] } ?? []
        }

        let littleEndian = magic == FAT_CIGAM || magic == FAT_CIGAM_64
        let entrySize = isFat64 ? 32 : 20
        guard data.count >= 8 else { return [] }
        let count = Int(data.number(at: 4, width: 4, littleEndian: littleEndian))
        guard count <= (data.count - 8) / entrySize else { return [] }
        let headerEnd = 8 + count * entrySize
        var ranges = Set<Range<Int>>()
        return (0..<count).compactMap { index in
            let entry = 8 + index * entrySize
            let width = isFat64 ? 8 : 4
            let offset = data.number(at: entry + 8, width: width, littleEndian: littleEndian)
            let size = data.number(at: entry + 8 + width, width: width, littleEndian: littleEndian)
            guard offset >= UInt64(headerEnd), offset <= UInt64(data.count),
                  size <= UInt64(data.count) - offset else { return nil }
            let range = Int(offset)..<Int(offset + size)
            guard ranges.insert(range).inserted,
                  let slice = parseSlice(data, range: range, includeDependencies: includeDependencies),
                  UInt32(bitPattern: slice.architecture.cpuTypeValue) == data.number(at: entry, width: 4, littleEndian: littleEndian),
                  UInt32(bitPattern: slice.architecture.cpuSubtype) == data.number(at: entry + 4, width: 4, littleEndian: littleEndian)
            else { return nil }
            return slice
        }
    }

    private static func parseSlice(_ data: Data, range: Range<Int>, includeDependencies: Bool) -> Slice? {
        guard range.count >= 28 else { return nil }
        let start = range.lowerBound
        let magic = UInt32(data.number(at: start, width: 4, littleEndian: false))
        let is64 = magic == MH_MAGIC_64 || magic == MH_CIGAM_64
        guard is64 || magic == MH_MAGIC || magic == MH_CIGAM else { return nil }
        let littleEndian = magic == MH_CIGAM || magic == MH_CIGAM_64
        let headerSize = is64 ? 32 : 28
        guard range.count >= headerSize else { return nil }
        func read(_ offset: Int) -> UInt32 { UInt32(data.number(at: offset, width: 4, littleEndian: littleEndian)) }
        let cpu = Int32(bitPattern: read(start + 4))
        let subtype = Int32(bitPattern: read(start + 8))
        let commandCount = Int(read(start + 16))
        let commandBytes = Int(read(start + 20))
        guard commandBytes <= range.count - headerSize, commandCount <= commandBytes / 8 else { return nil }
        let end = start + headerSize + commandBytes
        var offset = start + headerSize
        var builds: [BuildInfo] = []
        var legacy: [BuildInfo] = []
        var uuid: UUID?
        var libraries: [Library] = []
        var rpaths: [String] = []

        for _ in 0..<commandCount {
            guard end - offset >= 8 else { return nil }
            let command = read(offset)
            let size = Int(read(offset + 4))
            guard size >= 8, size <= end - offset else { return nil }
            func commandPath(minimum: Int) -> String? {
                guard size >= minimum else { return nil }
                let stringOffset = Int(read(offset + 8))
                guard stringOffset >= minimum, stringOffset < size else { return nil }
                let bytes = data[(offset + stringOffset)..<(offset + size)]
                guard let terminator = bytes.firstIndex(of: 0), terminator > bytes.startIndex else { return nil }
                return String(bytes: bytes[..<terminator], encoding: .utf8)
            }
            switch command {
            case UInt32(LC_BUILD_VERSION) where size >= 24:
                builds.append(BuildInfo(platform: platformName(read(offset + 8)),
                                        minOS: version(read(offset + 12)), sdk: version(read(offset + 16))))
            case UInt32(LC_VERSION_MIN_MACOSX), UInt32(LC_VERSION_MIN_IPHONEOS), UInt32(LC_VERSION_MIN_TVOS), UInt32(LC_VERSION_MIN_WATCHOS):
                if size >= 16, let platform = legacyPlatform[command] {
                    legacy.append(BuildInfo(platform: platform, minOS: version(read(offset + 8)), sdk: version(read(offset + 12))))
                }
            case UInt32(LC_UUID) where size >= 24:
                let hex = data[(offset + 8)..<(offset + 24)].map { String(format: "%02x", $0) }
                uuid = UUID(uuidString: [hex[0..<4], hex[4..<6], hex[6..<8], hex[8..<10], hex[10..<16]]
                    .map { $0.joined() }.joined(separator: "-"))
            case LC_RPATH where includeDependencies:
                if let path = commandPath(minimum: 12) { rpaths.append(path) }
            case UInt32(LC_LOAD_DYLIB), LC_LOAD_WEAK_DYLIB, LC_REEXPORT_DYLIB, LC_LOAD_UPWARD_DYLIB, UInt32(LC_LAZY_LOAD_DYLIB):
                if includeDependencies, let path = commandPath(minimum: 24) {
                    libraries.append(Library(path: path, command: command,
                                             currentVersion: version(read(offset + 16)), compatibilityVersion: version(read(offset + 20))))
                }
            default: break
            }
            offset += size
        }
        guard offset == end else { return nil }
        let (name, cpuName, bits) = describeCPU(cpu, subtype: subtype, is64: is64)
        let architecture = ArchInfo(name: name, cpuType: cpuName, cpuTypeValue: cpu, cpuSubtype: subtype,
                                    bits: bits, fileSize: UInt64(range.count), offsetInFat: UInt64(start),
                                    builds: builds.isEmpty ? legacy : builds, uuid: uuid)
        return Slice(architecture: architecture, libraries: libraries, rpaths: rpaths)
    }

    private static let legacyPlatform: [UInt32: String] = [
        UInt32(LC_VERSION_MIN_MACOSX): "macOS", UInt32(LC_VERSION_MIN_IPHONEOS): "iOS",
        UInt32(LC_VERSION_MIN_TVOS): "tvOS", UInt32(LC_VERSION_MIN_WATCHOS): "watchOS"
    ]

    private static func platformName(_ value: UInt32) -> String {
        switch value {
        case 1: "macOS"
        case 2: "iOS"
        case 3: "tvOS"
        case 4: "watchOS"
        case 5: "bridgeOS"
        case 6: "Mac Catalyst"
        case 7: "iOS Simulator"
        case 8: "tvOS Simulator"
        case 9: "watchOS Simulator"
        case 10: "DriverKit"
        case 11: "visionOS"
        case 12: "visionOS Simulator"
        default: "Platform \(value)"
        }
    }

    private static func version(_ value: UInt32) -> String? {
        guard value != 0 else { return nil }
        let major = value >> 16
        let minor = (value >> 8) & 0xff
        let patch = value & 0xff
        return patch == 0 ? "\(major).\(minor)" : "\(major).\(minor).\(patch)"
    }

    private static func describeCPU(_ cpu: Int32, subtype: Int32, is64: Bool) -> (String, String, Int) {
        let sub = UInt32(bitPattern: subtype) & 0x00ffffff
        switch cpu {
        case CPU_TYPE_ARM64:
            switch sub {
            case 0, 1: return ("arm64", "ARM 64-bit", 64)
            case 2: return ("arm64e", "ARM 64-bit (arm64e, PAC)", 64)
            case 3: return ("arm64.x1", "ARM 64-bit (arm64.x1)", 64)
            case 12: return ("arm64e.x1", "ARM 64-bit (arm64e.x1, PAC)", 64)
            default: return ("arm64(sub=\(sub))", "ARM 64-bit", 64)
            }
        case CPU_TYPE_ARM64_32: return ("arm64_32", "ARM 64-bit (ILP32)", 32)
        case CPU_TYPE_ARM: return ("arm", "ARM", 32)
        case CPU_TYPE_X86_64 where sub == 8: return ("x86_64h", "Intel x86_64 Haswell", 64)
        case CPU_TYPE_X86_64: return ("x86_64", "Intel x86_64", 64)
        case CPU_TYPE_X86: return ("i386", "Intel x86", 32)
        case CPU_TYPE_POWERPC64: return ("ppc64", "PowerPC 64-bit", 64)
        case CPU_TYPE_POWERPC: return ("ppc", "PowerPC", 32)
        default: return ("unknown(0x\(String(UInt32(bitPattern: cpu), radix: 16)))", "Unknown", is64 ? 64 : 32)
        }
    }
}

private extension Data {
    /// 调用方先校验整个记录或命令范围，再读取其中的固定字段。
    func number(at offset: Int, width: Int, littleEndian: Bool) -> UInt64 {
        var value: UInt64 = 0
        for index in 0..<width {
            let position = littleEndian ? offset + width - 1 - index : offset + index
            value = (value << 8) | UInt64(self[position])
        }
        return value
    }
}
