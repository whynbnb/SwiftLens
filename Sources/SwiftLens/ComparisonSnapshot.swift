import Foundation

/// The raw inputs needed to compare a release after its original bundle is gone.
struct ComparisonSnapshot: Codable {
    static let fileExtension = "swiftlenssnapshot"
    static let maximumFileSize = 128 * 1024 * 1024
    static let baselinesDirectory = URL.applicationSupportDirectory.appendingPathComponent("SwiftLens/Baselines", isDirectory: true)

    static func capture(_ url: URL) throws -> Self {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard let app = AppInfoLoader.loadForComparison(url: url) else { throw CocoaError(.fileReadCorruptFile) }
        return try Self(app)
    }

    struct Signature: Codable {
        let teamIdentifier: String?
        let identifier: String?
        let leafSHA256: String?
        let state: CodeSignInfo.SignedState
        let validity: CodeSignInfo.Validity
        let strictValidity: CodeSignInfo.Validity
        let distribution: CodeSignInfo.Distribution
        let notarization: CodeSignInfo.Notarization
        let hasStapledTicket: Bool?
        let hasHardenedRuntime: Bool
        let hasLibraryValidation: Bool?
        let isSandboxed: Bool?
    }

    struct LaunchItem: Codable {
        let relativePath: String
        let label: String
        let plist: Data?

        var configurationRows: [(String, String)] {
            LaunchAgentItem(relativePath: relativePath, label: label, kind: .agent,
                           plist: plist.map(ComparisonSnapshot.dictionary)).configurationRows
        }
    }

    let formatVersion: Int
    let capturedAt: Date
    let originalFileName: String
    let displayName: String?
    let bundleName: String?
    let bundleIdentifier: String?
    let bundleShortVersion: String?
    let bundleVersion: String?
    let executableName: String?
    let applicationCategoryType: String?
    let minimumOSVersion: String?
    let sdkVersion: String?
    let fileSize: UInt64
    let totalFiles: Int
    let scanComplete: Bool
    let roles: Set<BundleRole>
    let sizeBreakdown: [SizeBreakdownItem]
    let comparisonFiles: [String: BundleFileSnapshot]
    let architectures: [ArchitectureReader.ArchInfo]
    let dependencies: DependencyInfo?
    let subBundles: [SubBundle]
    let privacyManifests: [PrivacyManifest]
    let launchAgents: [LaunchItem]
    let urlTypes: [BundleURLType]
    let hasMASReceipt: Bool
    let signature: Signature
    private let plist: Data
    private let entitlementPlist: Data

    var rawInfoPlist: [String: Any] { Self.dictionary(plist) }
    var entitlements: [String: Any] { Self.dictionary(entitlementPlist) }
    var documentTypes: [[String: Any]] {
        let value = rawInfoPlist["CFBundleDocumentTypes"]
        return (value as? [[String: Any]]) ?? (value as? [String: Any]).map { [$0] } ?? []
    }
    var name: String { displayName ?? bundleName ?? (originalFileName as NSString).deletingPathExtension }

    init(_ info: AppInfo) throws {
        formatVersion = 1
        capturedAt = Date()
        originalFileName = info.bundleURL.lastPathComponent
        displayName = info.displayName
        bundleName = info.bundleName
        bundleIdentifier = info.bundleIdentifier
        bundleShortVersion = info.bundleShortVersion
        bundleVersion = info.bundleVersion
        executableName = info.executableName
        applicationCategoryType = info.applicationCategoryType
        minimumOSVersion = info.minimumOSVersion
        sdkVersion = info.sdkVersion
        fileSize = info.fileSize
        totalFiles = info.bundleTree.totalFiles
        scanComplete = info.bundleTree.scanComplete
        roles = info.bundleTree.roles
        sizeBreakdown = info.sizeBreakdown
        comparisonFiles = info.bundleTree.comparisonFiles
        architectures = info.architectures
        let root = info.bundleURL.standardizedFileURL.path + "/"
        let resolvedRoot = info.resolvedBundlePath + "/"
        dependencies = info.dependencies.map { source in
            let entries = source.entries.map { entry in
                DependencyInfo.Entry(path: entry.path, references: entry.references.map { ref in
                    let path = ref.resolvedPath.map { path in
                        [root, resolvedRoot].first { path.hasPrefix($0) }.map { String(path.dropFirst($0.count)) } ?? path
                    }
                    return .init(architecture: ref.architecture, kind: ref.kind, currentVersion: ref.currentVersion,
                                 compatibilityVersion: ref.compatibilityVersion, status: ref.status,
                                 resolvedPath: path, matchedRPath: ref.matchedRPath)
                })
            }
            return .init(entries: entries, runPaths: source.runPaths)
        }
        subBundles = info.subBundles
        privacyManifests = info.privacyManifests
        launchAgents = try info.launchAgents.map { item in
            LaunchItem(relativePath: item.relativePath, label: item.label, plist: try item.plist.map(Self.encodePlist))
        }
        urlTypes = info.urlTypes
        hasMASReceipt = info.hasMASReceipt
        let cs = info.codeSign
        signature = .init(teamIdentifier: cs.teamIdentifier, identifier: cs.identifier, leafSHA256: cs.certificates.first?.sha256,
                          state: cs.state, validity: cs.validity, strictValidity: cs.strictValidity, distribution: cs.distribution,
                          notarization: cs.notarization, hasStapledTicket: cs.hasStapledTicket,
                          hasHardenedRuntime: cs.hasHardenedRuntime, hasLibraryValidation: cs.hasLibraryValidation,
                          isSandboxed: info.isSandboxed)
        plist = try Self.encodePlist(info.rawInfoPlist)
        entitlementPlist = try Self.encodePlist(cs.entitlements ?? [:])
    }

    static func read(_ url: URL) throws -> Self {
        guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        guard let data = try file.read(upToCount: maximumFileSize + 1), data.count <= maximumFileSize else {
            throw CocoaError(.fileReadTooLarge)
        }
        let decoder = JSONDecoder()
        let version = try decoder.decode(Format.self, from: data)
        guard version.formatVersion == 1 else { throw CocoaError(.fileReadUnsupportedScheme) }
        let snapshot = try decoder.decode(Self.self, from: data)
        let maxSize = UInt64(Int64.max)
        guard snapshot.fileSize <= maxSize, snapshot.totalFiles >= 0,
              snapshot.comparisonFiles.values.allSatisfy({ $0.size <= maxSize }),
              snapshot.sizeBreakdown.allSatisfy({ $0.size <= maxSize }),
              Set(snapshot.sizeBreakdown.map(\.name)).count == snapshot.sizeBreakdown.count,
              Set(snapshot.subBundles.map(\.relativePath)).count == snapshot.subBundles.count,
              Set(snapshot.privacyManifests.map(\.path)).count == snapshot.privacyManifests.count,
              Set(snapshot.launchAgents.map(\.relativePath)).count == snapshot.launchAgents.count,
              Set(snapshot.dependencies?.entries.map(\.path) ?? []).count == (snapshot.dependencies?.entries.count ?? 0),
              isDictionary(snapshot.plist), isDictionary(snapshot.entitlementPlist),
              snapshot.launchAgents.allSatisfy({ $0.plist.map(isDictionary) ?? true }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return snapshot
    }

    func write(to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(self)
        guard data.count <= Self.maximumFileSize else { throw CocoaError(.fileWriteOutOfSpace) }
        try data.write(to: url, options: .atomic)
    }

    func saveBaseline() throws -> URL {
        let folder = Self.baselinesDirectory
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let stem = [name, bundleShortVersion, bundleVersion].compactMap { $0 }.joined(separator: " ")
        let safeName = stem.map { $0.isLetter || $0.isNumber || " ._-".contains($0) ? $0 : "_" }
        let file = folder.appendingPathComponent("\(String(safeName.prefix(30))) - \(UUID().uuidString)")
            .appendingPathExtension(Self.fileExtension)
        try write(to: file)
        return file
    }

    private struct Format: Decodable { let formatVersion: Int }

    private static func encodePlist(_ value: [String: Any]) throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: value, format: .binary, options: 0)
    }

    private static func dictionary(_ data: Data) -> [String: Any] {
        (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any] ?? [:]
    }

    private static func isDictionary(_ data: Data) -> Bool {
        (try? PropertyListSerialization.propertyList(from: data, format: nil)) is [String: Any]
    }
}
