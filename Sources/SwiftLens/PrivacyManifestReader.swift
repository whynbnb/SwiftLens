import Foundation

// MARK: - PrivacyInfo.xcprivacy / App Store 收据

/// 一份 PrivacyInfo.xcprivacy 的解析结果。
struct PrivacyManifest: Identifiable, Codable {
    struct AccessedAPI: Identifiable, Codable {
        var id: String { "\(type)|\(reasons.joined(separator: ","))" }
        let type: String
        let reasons: [String]
    }

    struct CollectedData: Codable {
        let type: String
        let linked: Bool?
        let tracking: Bool?
        let purposes: [String]

        var detail: String {
            let linkedText = linked.map { $0 ? "YES" : "NO" } ?? "—"
            let trackingText = tracking.map { $0 ? "YES" : "NO" } ?? "—"
            let purposesText = purposes.isEmpty ? "—" : purposes.sorted().joined(separator: ", ")
            return "\(L10n.t(.privacyDataLinked)): \(linkedText) · \(L10n.t(.privacyTracking)): \(trackingText) · \(L10n.t(.privacyDataPurposes)): \(purposesText)"
        }
    }

    var id: String { path }
    let path: String                  // 相对 app bundle 的路径
    let accessedAPIs: [AccessedAPI]
    let collectedDataDetails: [CollectedData]
    var collectedData: [String] { collectedDataDetails.map(\.type) }
    let trackingDomains: [String]
    let tracking: Bool?

    var isEmpty: Bool {
        accessedAPIs.isEmpty && collectedData.isEmpty
            && trackingDomains.isEmpty && tracking == nil
    }
}

enum PrivacyManifestReader {

    /// 文件树的完整扫描已发现所有同名文件；用实际路径去除 Framework 符号链接别名。
    static func read(bundleURL: URL, candidates: [URL]) -> [PrivacyManifest] {
        let root = bundleURL.resolvingSymlinksInPath().standardizedFileURL.path + "/"
        var seen = Set<String>()
        var manifests: [PrivacyManifest] = []
        for url in candidates {
            let resolved = url.resolvingSymlinksInPath().standardizedFileURL
            let path = resolved.path
            guard path.hasPrefix(root), seen.insert(path).inserted,
                  let plist = InfoPlistParser.read(at: resolved)?.values else { continue }
            let relative = String(path.dropFirst(root.count))
            manifests.append(parse(plist: plist, path: relative))
        }
        return manifests.sorted { $0.path < $1.path }
    }

    private static func parse(plist: [String: Any], path: String) -> PrivacyManifest {
        var apis: [PrivacyManifest.AccessedAPI] = []
        if let raw = plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]] {
            for item in raw {
                let type = (item["NSPrivacyAccessedAPIType"] as? String) ?? "—"
                let reasons = (item["NSPrivacyAccessedAPITypeReasons"] as? [Any])?
                    .map { InfoPlistParser.describe($0) } ?? []
                apis.append(PrivacyManifest.AccessedAPI(type: type, reasons: reasons))
            }
        }
        func boolean(_ value: Any?) -> Bool? {
            guard let number = value as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() else { return nil }
            return number.boolValue
        }
        let collected = (plist["NSPrivacyCollectedDataTypes"] as? [[String: Any]])?.compactMap { entry -> PrivacyManifest.CollectedData? in
            guard let type = entry["NSPrivacyCollectedDataType"] as? String else { return nil }
            return .init(type: type, linked: boolean(entry["NSPrivacyCollectedDataTypeLinked"]),
                         tracking: boolean(entry["NSPrivacyCollectedDataTypeTracking"]),
                         purposes: entry["NSPrivacyCollectedDataTypePurposes"] as? [String] ?? [])
        } ?? []
        let domains = (plist["NSPrivacyTrackingDomains"] as? [Any])?
            .map { InfoPlistParser.describe($0) } ?? []
        return PrivacyManifest(
            path: path,
            accessedAPIs: apis,
            collectedDataDetails: collected,
            trackingDomains: domains,
            tracking: boolean(plist["NSPrivacyTracking"])
        )
    }

    /// App Store 收据（MAS 应用通常包含 Contents/_MASReceipt/receipt）。
    static func hasMASReceipt(bundleURL: URL) -> Bool {
        let candidates = [
            bundleURL.appendingPathComponent("Contents/_MASReceipt/receipt"),
            bundleURL.appendingPathComponent("_MASReceipt/receipt")
        ]
        return candidates.contains { FileManager.default.fileExists(atPath: $0.path) }
    }
}
