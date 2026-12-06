import Foundation

// MARK: - 子 bundle 扫描

/// 扫描 .app 包内嵌的子 bundle（Frameworks / PlugIns / XPCServices / Helpers / Library/LoginItems）。
struct SubBundle: Identifiable, Codable {
    // 用相对路径作 id, 身份稳定 (重渲染/diff 不抖动)
    var id: String { relativePath }
    let kind: Kind
    let relativePath: String        // 相对父 .app 路径
    let bundleIdentifier: String?
    let bundleVersion: String?
    let shortVersion: String?
    let buildVersion: String?
    let executableName: String?
    let signatureState: CodeSignInfo.SignedState
    let signatureType: String?       // "adhoc" / "valid" 等
    let runtimeVersion: String?
    let teamIdentifier: String?
    /// 基础验证（签名结构）
    let validity: CodeSignInfo.Validity
    /// 严格验证（资源封印 / 嵌套代码）
    let strictValidity: CodeSignInfo.Validity
    /// 该子 bundle 主可执行文件包含的架构（如 ["arm64", "x86_64"]）
    let architectures: [String]
    /// App Extension: NSExtensionPointIdentifier / NSExtensionPrincipalClass
    let extensionPoint: String?
    let principalClass: String?
    /// XPC Service: ServiceType / RunLoopType
    let xpcServiceType: String?
    let xpcRunLoopType: String?
    let note: String?                // 比如签名失败原因

    enum Kind: String, Codable {
        case framework = "Framework"
        case app       = "Helper App"
        case xpc       = "XPC"
        case kext      = "Kernel Extension"
        case plugin    = "Plug-in"
        case loginItem = "Login Item"
        case executable = "Helper Executable"
        case systemExtension = "System Extension"
        case other     = "Bundle"
    }
}

struct SubBundleScanResult {
    let subBundles: [SubBundle]
    let totalSize: UInt64
}

struct ComponentDetails {
    let executablePath: String?
    let architectures: [ArchitectureReader.ArchInfo]
    let dependencies: DependencyInfo?
    let entitlements: [(String, String)]
    let minimumOS: [(String, String)]
    let signatureState: CodeSignInfo.SignedState
}

enum SubBundleScanner {
    static func inspect(parent: URL, path: String, kind: SubBundle.Kind) -> ComponentDetails? {
        let work = parent.appendingPathComponent(path).resolvingSymlinksInPath().standardizedFileURL
        let root = parent.resolvingSymlinksInPath().standardizedFileURL.path + "/"
        guard work.path.hasPrefix(root), FileManager.default.fileExists(atPath: work.path) else { return nil }
        let plist = findInfoPlist(at: work).flatMap { InfoPlistParser.read(at: $0)?.values } ?? [:]
        let executable = (kind == .executable ? work : executablePath(at: work, plist: plist))?.resolvingSymlinksInPath()
        let slices = executable.map { ArchitectureReader.readSlices(at: $0) } ?? []
        let separateProcess = [.app, .xpc, .loginItem, .executable, .systemExtension].contains(kind)
        let dependencies = executable.flatMap {
            MachODependencyReader.read(image: $0, processExecutable: separateProcess ? $0 : nil, slices: slices)
        }
        let signing = CodeSignReader.read(for: work, architectures: slices.map(\.architecture))
        let minimumOS = ["LSMinimumSystemVersion", "MinimumOSVersion", "LSMinimumSystemVersionByArchitecture"].compactMap { key in
            plist[key].map { (key, InfoPlistParser.describe($0)) }
        }
        return ComponentDetails(executablePath: executable.map { String($0.path.dropFirst(root.count)) },
                                architectures: slices.map(\.architecture), dependencies: dependencies,
                                entitlements: signing.entitlements.map { InfoPlistParser.flatten($0) } ?? [],
                                minimumOS: minimumOS, signatureState: signing.state)
    }

    static func scan(parent: URL, candidates: [URL], directorySizes: [String: UInt64], mainApp: URL?) -> SubBundleScanResult {
        let root = parent.resolvingSymlinksInPath().standardizedFileURL.path + "/"
        let mainPath = mainApp?.resolvingSymlinksInPath().standardizedFileURL.path
        var seen = Set<String>()
        var countedRoots = Set<String>()
        var out: [SubBundle] = []
        var totalSize: UInt64 = 0
        for candidate in candidates.sorted(by: { $0.path < $1.path }) {
            let url = candidate.resolvingSymlinksInPath().standardizedFileURL
            guard url.path.hasPrefix(root), url.path != mainPath, seen.insert(url.path).inserted else { continue }
            let path = String(url.path.dropFirst(root.count))
            let kind: SubBundle.Kind
            let plist: [String: Any]
            let size: UInt64
            var architectures: [String] = []
            if let directorySize = directorySizes[path], let plistURL = findInfoPlist(at: url) {
                kind = inferKind(at: url)
                plist = InfoPlistParser.read(at: plistURL)?.values ?? [:]
                size = directorySize
                if let executable = executablePath(at: url, plist: plist) {
                    architectures = ArchitectureReader.archNames(at: executable)
                }
            } else if directorySizes[path] == nil, InfoPlistParser.isExecutable(url, inside: parent) {
                kind = .executable
                plist = [:]
                size = UInt64(max(0, (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0))
                architectures = ArchitectureReader.archNames(at: url)
            } else {
                continue
            }
            out.append(parseSubBundle(at: url, kind: kind, relativePath: path, plist: plist, architectures: architectures))
            var ancestor = ""
            let alreadyCounted = path.split(separator: "/").dropLast().contains { component in
                ancestor = ancestor.isEmpty ? String(component) : ancestor + "/" + component
                return countedRoots.contains(ancestor)
            }
            if !alreadyCounted {
                totalSize += size
                countedRoots.insert(path)
            }
        }

        // 按类型再路径排序，便于浏览
        out.sort { lhs, rhs in
            (lhs.kind.rawValue, lhs.relativePath) < (rhs.kind.rawValue, rhs.relativePath)
        }
        return SubBundleScanResult(subBundles: out, totalSize: totalSize)
    }

    // MARK: Helpers
    /// 在多种典型 bundle 布局下寻找 Info.plist
    static func findInfoPlist(at url: URL) -> URL? {
        let candidates = [
            url.appendingPathComponent("Contents/Info.plist"),                  // .app / kext / plugin
            url.appendingPathComponent("Info.plist"),                           // 主包退化布局
            url.appendingPathComponent("Versions/Current/Resources/Info.plist"),// framework
            url.appendingPathComponent("Resources/Info.plist")
        ]
        for c in candidates {
            if FileManager.default.fileExists(atPath: c.path) { return c }
        }
        // 找不到 Current, 试 Versions/<第一个> / Resources
        if let versions = try? FileManager.default.contentsOfDirectory(
            atPath: url.appendingPathComponent("Versions").path
        ) {
            for v in versions.sorted() {
                let c = url.appendingPathComponent("Versions/\(v)/Resources/Info.plist")
                if FileManager.default.fileExists(atPath: c.path) { return c }
            }
        }
        return nil
    }

    private static func inferKind(at url: URL) -> SubBundle.Kind {
        if url.deletingLastPathComponent().lastPathComponent == "LoginItems" { return .loginItem }
        switch url.pathExtension.lowercased() {
        case "framework": return .framework
        case "app":       return .app
        case "xpc":       return .xpc
        case "kext":      return .kext
        case "systemextension", "dext": return .systemExtension
        case "plugin", "appex", "qlgenerator", "mdimporter", "action": return .plugin
        default:          return .other
        }
    }

    private static func parseSubBundle(at url: URL, kind: SubBundle.Kind, relativePath: String,
                                       plist: [String: Any], architectures: [String]) -> SubBundle {
        func pull(_ key: String) -> String? {
            if let s = plist[key] as? String { return s }
            if let v = plist[key] { return InfoPlistParser.describe(v) }
            return nil
        }
        let shortVersion = pull("CFBundleShortVersionString")
        let buildVersion = pull("CFBundleVersion")

        // 轻量签名 + 架构审计 —— 使用 Security 框架与 Mach-O 头解析 (沙盒兼容)
        let sign = quickSign(at: url)
        let extensionInfo = plist["NSExtension"] as? [String: Any]
        let xpcInfo = plist["XPCService"] as? [String: Any]

        return SubBundle(
            kind: kind,
            relativePath: relativePath,
            bundleIdentifier: pull("CFBundleIdentifier"),
            bundleVersion: shortVersion ?? buildVersion,
            shortVersion: shortVersion,
            buildVersion: buildVersion,
            executableName: pull("CFBundleExecutable") ?? (kind == .executable ? url.lastPathComponent : nil),
            signatureState: sign.state,
            signatureType: sign.signatureType,
            runtimeVersion: sign.runtimeVersion,
            teamIdentifier: sign.teamIdentifier,
            validity: sign.validity,
            strictValidity: sign.strictValidity,
            architectures: architectures,
            extensionPoint: extensionInfo?["NSExtensionPointIdentifier"] as? String,
            principalClass: extensionInfo?["NSExtensionPrincipalClass"] as? String,
            xpcServiceType: xpcInfo?["ServiceType"] as? String,
            xpcRunLoopType: xpcInfo?["RunLoopType"] as? String,
            note: nil
        )
    }

    /// 定位子 bundle 的主可执行文件（framework 使用 Versions/<v>/<exec> 布局）。
    private static func executablePath(at url: URL, plist: [String: Any]) -> URL? {
        let rawName = plist["CFBundleExecutable"] as? String
        let execName = rawName.flatMap { $0.isEmpty || $0.contains("/") ? nil : $0 }
            ?? url.deletingPathExtension().lastPathComponent
        var candidates: [URL] = [
            url.appendingPathComponent("Contents/MacOS/\(execName)"),
            url.appendingPathComponent("Versions/Current/\(execName)"),
            url.appendingPathComponent(execName)
        ]
        let versions = url.appendingPathComponent("Versions")
        if let entries = try? FileManager.default.contentsOfDirectory(atPath: versions.path) {
            for v in entries.sorted() where v != "Current" {
                candidates.append(versions.appendingPathComponent("\(v)/\(execName)"))
            }
        }
        return candidates.first { InfoPlistParser.isExecutable($0, inside: url) }
    }

    private struct SignResult {
        let state: CodeSignInfo.SignedState
        let signatureType: String?
        let runtimeVersion: String?
        let teamIdentifier: String?
        let validity: CodeSignInfo.Validity
        let strictValidity: CodeSignInfo.Validity
    }

    /// 沙盒兼容的轻量签名检查: SecStaticCode + SecCodeCopySigningInformation
    private static func quickSign(at url: URL) -> SignResult {
        var staticCode: SecStaticCode?
        let createStatus = SecStaticCodeCreateWithPath(
            url as CFURL,
            SecCSFlags(rawValue: 0),
            &staticCode
        )
        guard createStatus == errSecSuccess, let code = staticCode else {
            return SignResult(state: .unknown, signatureType: nil, runtimeVersion: nil,
                              teamIdentifier: nil, validity: .untested, strictValidity: .untested)
        }
        var infoDict: CFDictionary?
        // 仅 kSecCSSigningInformation; 附加 kSecCSEntitlements 会导致调用失败
        let signStatus = SecCodeCopySigningInformation(
            code,
            SecCSFlags(rawValue: kSecCSSigningInformation),
            &infoDict
        )
        guard signStatus == errSecSuccess, let dict = infoDict as? [String: Any] else {
            if signStatus == errSecCSUnsigned {
                return SignResult(state: .unsigned, signatureType: nil, runtimeVersion: nil,
                                  teamIdentifier: nil, validity: .untested, strictValidity: .untested)
            }
            return SignResult(state: .unknown, signatureType: nil, runtimeVersion: nil,
                              teamIdentifier: nil, validity: .untested, strictValidity: .untested)
        }
        // 未签名代码对象可能仍返回成功, 但只有 main-executable 键, 无签名数据。
        // 需以真实签名字段判定, 否则未签名子 bundle 会被误报为「已签名」。
        guard dict["identifier"] != nil || dict["cdhashes"] != nil || dict["flags"] != nil else {
            return SignResult(state: .unsigned, signatureType: nil, runtimeVersion: nil,
                              teamIdentifier: nil, validity: .untested, strictValidity: .untested)
        }
        let flags = (dict["flags"] as? NSNumber)?.uint32Value ?? 0
        let isAdhoc = flags & 0x2 != 0   // CS_ADHOC
        let isRuntime = flags & 0x10000 != 0  // CS_RUNTIME
        let state: CodeSignInfo.SignedState = isAdhoc ? .adhoc : .signed
        let sigType: String? = isAdhoc ? "adhoc" : "signed"
        let runtime: String? = isRuntime ? "Hardened Runtime" : nil
        let team = dict["teamid"] as? String

        let validity = CodeSignReader.validity(for: CodeSignReader.validationStatus(code: code, strict: false))
        let strictValidity = CodeSignReader.validity(for: CodeSignReader.validationStatus(code: code, strict: true))
        return SignResult(state: state, signatureType: sigType, runtimeVersion: runtime,
                          teamIdentifier: team, validity: validity, strictValidity: strictValidity)
    }
}
