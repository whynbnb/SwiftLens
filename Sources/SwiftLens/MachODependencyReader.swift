import Foundation
import MachO

struct DependencyInfo: Codable {
    struct Entry: Identifiable, Codable {
        var id: String { path }
        let path: String
        let references: [Reference]

        var resolvedPath: String? { references.compactMap(\.resolvedPath).first }
        var missingArchs: [String] { Array(Set(references.filter { $0.status == .archMismatch }.map(\.architecture))).sorted() }
        var kind: Kind { references.first { $0.kind != .weak }?.kind ?? .weak }
        var status: Status {
            if references.allSatisfy({ $0.status == .system }) { return .system }
            if references.contains(where: { $0.status == .missing && $0.kind != .weak }) { return .missing }
            if references.contains(where: { $0.status == .archMismatch && $0.kind != .weak }) { return .archMismatch }
            if references.contains(where: { $0.status == .unverified && $0.kind != .weak }) { return .unverified }
            if references.allSatisfy({ $0.status == .missing }) { return .missing }
            if references.allSatisfy({ $0.status == .archMismatch }) { return .archMismatch }
            if references.allSatisfy({ $0.status == .unverified }) { return .unverified }
            return .ok
        }

        enum Kind: String, Codable {
            case normal, weak, reexport, upward, lazy

            init(command: UInt32) {
                switch command {
                case LC_LOAD_WEAK_DYLIB: self = .weak
                case LC_REEXPORT_DYLIB: self = .reexport
                case LC_LOAD_UPWARD_DYLIB: self = .upward
                case UInt32(LC_LAZY_LOAD_DYLIB): self = .lazy
                default: self = .normal
                }
            }
        }

        enum Status: String, Codable {
            case system, ok, missing, archMismatch, unverified

            var label: L10n.Key {
                switch self {
                case .system: .depSystem
                case .ok: .depOk
                case .missing: .depMissing
                case .archMismatch: .depArchMismatch
                case .unverified: .depUnverified
                }
            }
        }
    }

    struct Reference: Codable {
        let architecture: String
        let kind: Entry.Kind
        let currentVersion: String?
        let compatibilityVersion: String?
        let status: Entry.Status
        let resolvedPath: String?
        let matchedRPath: String?
    }

    struct RunPaths: Codable {
        let architecture: String
        let paths: [String]
    }

    let entries: [Entry]
    let runPaths: [RunPaths]

    var rpaths: [String] { Array(Set(runPaths.flatMap(\.paths))).sorted() }
    var total: Int { entries.count }
    var systemCount: Int { entries.filter { $0.status == .system }.count }
    var missing: [Entry] { entries.filter { $0.references.contains { $0.status == .missing && $0.kind != .weak } } }
    var weak: [Entry] { entries.filter { $0.references.contains { $0.kind == .weak } } }
    var archMismatches: [Entry] { entries.filter { $0.references.contains { $0.status == .archMismatch && $0.kind != .weak } } }
}

enum MachODependencyReader {
    static func read(executable: URL, slices: [ArchitectureReader.Slice]) -> DependencyInfo? {
        read(image: executable, processExecutable: executable, slices: slices)
    }

    static func read(image: URL, processExecutable: URL?, slices: [ArchitectureReader.Slice]) -> DependencyInfo? {
        guard !slices.isEmpty else { return nil }
        let loaderDirectory = image.deletingLastPathComponent()
        let execDirectory = processExecutable?.deletingLastPathComponent()
        var references: [String: [DependencyInfo.Reference]] = [:]
        var runPaths: [DependencyInfo.RunPaths] = []
        var architecturesByPath: [URL: [ArchitectureReader.ArchInfo]] = [:]
        for slice in slices {
            let architecture = slice.architecture
            runPaths.append(.init(architecture: architecture.name, paths: slice.rpaths))
            for library in slice.libraries {
                let result: (DependencyInfo.Entry.Status, String?, String?)
                if isSystemPath(library.path) {
                    result = (.system, nil, nil)
                } else if let match = resolve(library.path, loaderDirectory: loaderDirectory, execDirectory: execDirectory, rpaths: slice.rpaths) {
                    let url = match.url.resolvingSymlinksInPath()
                    let available = architecturesByPath[url] ?? ArchitectureReader.readExecutable(at: url)
                    architecturesByPath[url] = available
                    let status: DependencyInfo.Entry.Status
                    if available.isEmpty {
                        status = .unverified
                    } else {
                        status = available.contains { compatible($0, with: architecture) } ? .ok : .archMismatch
                    }
                    result = (status, match.url.path, match.rpath)
                } else {
                    let requiresHost = processExecutable == nil && (library.path.hasPrefix("@rpath/") || library.path.hasPrefix("@executable_path/"))
                    result = (requiresHost ? .unverified : .missing, nil, nil)
                }
                references[library.path, default: []].append(.init(
                    architecture: architecture.name, kind: .init(command: library.command),
                    currentVersion: library.currentVersion, compatibilityVersion: library.compatibilityVersion,
                    status: result.0, resolvedPath: result.1, matchedRPath: result.2))
            }
        }
        let entries = references.keys.sorted().map { DependencyInfo.Entry(path: $0, references: references[$0] ?? []) }
        return DependencyInfo(entries: entries, runPaths: runPaths)
    }

    private static func compatible(_ library: ArchitectureReader.ArchInfo, with executable: ArchitectureReader.ArchInfo) -> Bool {
        guard library.cpuTypeValue == executable.cpuTypeValue else { return false }
        if library.cpuTypeValue == CPU_TYPE_ARM64 && library.name.hasPrefix("arm64e") {
            return executable.name.hasPrefix("arm64e")
        }
        if library.name == "x86_64h" { return executable.name == "x86_64h" }
        return true
    }

    private static func isSystemPath(_ path: String) -> Bool {
        ["/usr/lib/", "/System/Library/", "/System/iOSSupport/"].contains { path.hasPrefix($0) }
    }

    private static func resolve(_ path: String, loaderDirectory: URL, execDirectory: URL?, rpaths: [String]) -> (url: URL, rpath: String?)? {
        func expand(_ path: String) -> URL? {
            for (prefix, directory) in [("@executable_path", execDirectory), ("@loader_path", loaderDirectory)] {
                if path == prefix { return directory }
                if path.hasPrefix(prefix + "/") {
                    return directory?.appendingPathComponent(String(path.dropFirst(prefix.count + 1))).standardizedFileURL
                }
            }
            return path.hasPrefix("/") ? URL(fileURLWithPath: path).standardizedFileURL : nil
        }
        func isFile(_ url: URL) -> Bool {
            var isDirectory: ObjCBool = false
            return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && !isDirectory.boolValue
        }
        if path.hasPrefix("@rpath/") {
            let suffix = String(path.dropFirst("@rpath/".count))
            for rpath in rpaths {
                guard let root = expand(rpath) else { continue }
                let candidate = root.appendingPathComponent(suffix).standardizedFileURL
                if isFile(candidate) { return (candidate, rpath) }
            }
            return nil
        }
        guard let candidate = expand(path), isFile(candidate) else { return nil }
        return (candidate, nil)
    }
}
