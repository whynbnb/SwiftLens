import Foundation
import Security
import CryptoKit

// MARK: - 代码签名信息

struct CodeSignInfo {
    enum SignedState: String, Codable {
        case signed       = "signed"
        case adhoc        = "adhoc"
        case unsigned     = "unsigned"
        case unknown      = "unknown"
        /// 本地化展示名 (走 L10n, 受当前语言影响)
        var localizedName: String {
            switch self {
            case .signed:   return L10n.t(.ssSigned)
            case .adhoc:     return L10n.t(.ssAdhoc)
            case .unsigned:  return L10n.t(.ssUnsigned)
            case .unknown:   return L10n.t(.ssUnknown)
            }
        }
    }
    enum Validity: String, Codable {
        case valid    = "valid"
        case invalid  = "invalid"
        case untested = "untested"
        var localizedName: String {
            switch self {
            case .valid:    return L10n.t(.vValid)
            case .invalid:  return L10n.t(.vInvalid)
            case .untested: return L10n.t(.vUntested)
            }
        }
        /// 严格验证 (kSecCSStrictValidate) 结果的展示名, 与基础验证区分。
        var strictName: String {
            switch self {
            case .valid:    return L10n.t(.strictPass)
            case .invalid:  return L10n.t(.strictFail)
            case .untested: return L10n.t(.strictUntested)
            }
        }
    }
    enum Distribution: String, Codable {
        case devID          = "developer-id"
        case macAppStore    = "mac-app-store"
        case iosAppStore    = "ios-app-store"
        case appleSystem    = "apple-system"
        case unknown        = "unknown"
        var localizedName: String {
            switch self {
            case .devID:        return L10n.t(.nDevID)
            case .macAppStore:  return L10n.t(.nMAS)
            case .iosAppStore:  return L10n.t(.nIOSStore)
            case .appleSystem:  return L10n.t(.nAppleSystem)
            case .unknown:      return L10n.t(.nUnknown)
            }
        }
    }

    enum Notarization: String, Codable {
        case unverified
        case notApplicable = "not-applicable"

        var localizedName: String {
            L10n.t(self == .unverified ? .nUnverified : .nNotApplicable)
        }
    }

    let state: SignedState
    let validity: Validity
    let strictValidity: Validity
    let basicStatus: OSStatus?
    let strictStatus: OSStatus?
    let strictIssues: [ValidationIssue]
    let distribution: Distribution
    let notarization: Notarization
    let hasStapledTicket: Bool?
    let secureTimestamp: Date?
    let designatedRequirement: String?
    let inspectionStatus: OSStatus?

    struct ValidationIssue: Codable, Hashable {
        enum Kind: String, Codable {
            case added, altered, missing, sideband, recursive, component, architecture

            var title: L10n.Key {
                switch self {
                case .added: .signatureResourceAdded
                case .altered: .signatureResourceAltered
                case .missing: .signatureResourceMissing
                case .sideband: .signatureResourceSideband
                case .recursive: .signatureResourceRecursive
                case .component: .signatureFailedComponent
                case .architecture: .architectures
                }
            }
        }

        let kind: Kind
        let value: String
        let path: String?
    }

    /// 证书链详情（subject / issuer / 有效期 / SHA-256 指纹）
    struct CertificateInfo: Identifiable {
        var id: String { sha256 ?? summary }
        let summary: String
        let issuer: String?
        let notBefore: Date?
        let notAfter: Date?
        let sha256: String?

        var isExpired: Bool {
            guard let notAfter else { return false }
            return notAfter < Date()
        }

        /// 30 天内过期
        var isExpiringSoon: Bool {
            guard let notAfter, !isExpired else { return false }
            return notAfter.timeIntervalSinceNow < 30 * 24 * 3600
        }
    }

    /// 合成的签名详情文本（替代旧版 codesign -dvvv 输出）
    let detailRaw: String
    let identifier: String?
    let teamIdentifier: String?        // nil 时 UI 显示 "not set"
    let authorities: [String]        // 证书链 subject 列表
    let certificates: [CertificateInfo]
    let cdHash: String?              // 十六进制字符串 (20 bytes, truncated)
    let sliceCDHashes: [UInt64: String]
    let candidateCDHashFull: String? // 十六进制字符串 (32 bytes, full sha256)
    let hashType: String?            // sha256 / sha1
    let hashChoices: String?         // Hash choices, 如 "sha256"
    let signatureType: String?       // "adhoc" / "Developer ID" / "adhoc" 等
    let flags: String?               // 原始 flags 十六进制
    let decodedFlags: [String]       // 解码后的标志列表
    let format: String?
    let runtimeVersion: String?      // 管制化运行时的版本号, 如 "26.2.0"
    let signingTime: String?          // 签名时间
    let totalSignatures: String?      // 总签名数
    let chosenSignature: String?      // 选中签名索引
    let infoPlistEntries: String?     // 已纳入签名的 Info.plist 项数
    let signatureSize: String?        // 签名大小 (字节)
    let platformIdentifier: String?   // 平台标识
    let source: String?               // 签名位置, 如 "embedded"
    let entitlementsRaw: String?      // 由 entitlements dict 序列化的 XML plist
    let entitlements: [String: Any]?
    let error: String?

    /// 是否启用 Hardened Runtime（flags 中的 runtime 位）
    var hasHardenedRuntime: Bool {
        runtimeVersion != nil || decodedFlags.contains("runtime")
    }

    /// 签名显式要求 Library Validation；Hardened Runtime 的默认策略另算。
    var hasLibraryValidation: Bool? {
        guard flags != nil else { return nil }
        if let disabled = entitlements?["com.apple.security.cs.disable-library-validation"] as? Bool, disabled {
            return false
        }
        return decodedFlags.contains("library-validation") || hasHardenedRuntime
    }
}

enum CodeSignReader {

    static func read(for bundleURL: URL, isWrappedIOSApp: Bool = false,
                     architectures: [ArchitectureReader.ArchInfo] = []) -> CodeSignInfo {
        // 1. 创建 SecStaticCode 引用 (即使未签名也成功)
        var staticCode: SecStaticCode?
        let createStatus = SecStaticCodeCreateWithPath(
            bundleURL as CFURL,
            SecCSFlags(rawValue: 0),
            &staticCode
        )
        guard createStatus == errSecSuccess, let code = staticCode else {
            return makeUnavailable(status: createStatus)
        }

        // 2. 取签名信息字典 (kSecCSSigningInformation 即可, 已包含 entitlements-dict)
        var infoDict: CFDictionary?
        let signStatus = SecCodeCopySigningInformation(
            code,
            SecCSFlags(rawValue: kSecCSSigningInformation),
            &infoDict
        )
        guard signStatus == errSecSuccess, let dict = infoDict as? [String: Any] else {
            return makeUnavailable(status: signStatus)
        }

        // 3. 提取字段 (dict 键名来自 SecCode.h, 部分常量未导出到 Swift)
        let identifier   = dict["identifier"] as? String
        let teamIdentifier = dict["teamid"] as? String
        let format       = dict["format"] as? String
        let flagsValue   = (dict["flags"] as? NSNumber)?.uint32Value
        // cdhashes-full 是 dict: {算法编号 = Data(完整 hash)}
        //   1 = sha1 (20 bytes), 2 = sha256 (32 bytes)
        // cdhashes 是 [Data] 数组, 每个元素是 20 bytes 的 truncated hash
        //   顺序通常是 [sha1, sha256] (dual-algorithm apps)
        let cdHashFullDict = dict["cdhashes-full"] as? [AnyHashable: Data]
        let cdHashFullData_sha256 = cdHashFullDict?[2] ?? cdHashFullDict?[NSNumber(value: 2)]
        let cdHashFullData_sha1   = cdHashFullDict?[1] ?? cdHashFullDict?[NSNumber(value: 1)]
        let certs        = (dict["certificates"] as? [SecCertificate]) ?? []

        // 未签名 bundle (尤其是非标准布局 / 目录) 有时 SecCodeCopySigningInformation
        // 仍返回成功, 但字典里只有 "main-executable" 一个键, 没有任何签名数据。
        // 若只看调用是否成功, 会把未签名应用误报成「已签名」。以真实签名字段判定。
        let hasSignatureData = dict["identifier"] != nil
            || dict["cdhashes"] != nil
            || dict["flags"] != nil
            || !certs.isEmpty
        guard hasSignatureData else {
            return makeUnavailable(status: errSecCSUnsigned)
        }

        // 4. CDHash → hex
        // codesign 的 "CDHash=" 显示的是 sha256 truncated (前 20 字节),
        // 没有 sha256 时回退到 sha1, 再没有就用 cdhashes 数组最后一个
        let cdHash: String? = {
            if let chosen = dict[kSecCodeInfoUnique as String] as? Data {
                return chosen.map { String(format: "%02x", $0) }.joined()
            }
            if let full = cdHashFullData_sha256, full.count >= 20 {
                return Data(full.prefix(20)).map { String(format: "%02x", $0) }.joined()
            }
            if let arr = dict["cdhashes"] as? [Data], let last = arr.last {
                return last.map { String(format: "%02x", $0) }.joined()
            }
            return nil
        }()
        // CandidateCDHashFull: sha256 完整 (32 字节), 回退 sha1
        let candidateCDHashFull: String? = {
            if let full = cdHashFullData_sha256 {
                return full.map { String(format: "%02x", $0) }.joined()
            }
            if let full = cdHashFullData_sha1 {
                return full.map { String(format: "%02x", $0) }.joined()
            }
            return nil
        }()

        // 5. flags 解码
        let flagsHex = flagsValue.map { String(format: "0x%x", $0) }
        let decodedFlags = decodeFlags(flagsValue ?? 0)

        // 6. 证书链 → 详情 + authorities
        let certificates = certs.map { buildCertificateInfo($0) }
        let authorities = certificates.map(\.summary)

        // 6.5 Hash choices (digest-algorithms 数组 → sha256/sha1 字符串)
        let hashChoices: String? = {
            if let algs = dict["digest-algorithms"] as? [NSNumber] {
                return algs.map { Self.algoName($0.int32Value) }.joined(separator: ",")
            }
            if let alg = dict["digest-algorithm"] as? NSNumber {
                return Self.algoName(alg.int32Value)
            }
            return nil
        }()

        // 6.6 Signature size (cms blob 字节数)
        let signatureSize = (dict["cms"] as? Data).map { "\($0.count)" }

        // 6.7 Platform identifier / source
        let platformIdentifier = (dict["platform-identifier"] as? NSNumber).map { "\($0.intValue)" }
            ?? (dict["platform-identifier"] as? String)
        let source = dict["source"] as? String

        // 7. 判断签名状态
        let isAdhoc = (flagsValue ?? 0) & CS_ADHOC != 0
        let state: CodeSignInfo.SignedState
        let signatureType: String?
        if isAdhoc {
            state = .adhoc
            signatureType = "adhoc"
        } else {
            state = .signed
            // 若证书链首张含 "Developer ID Application" → Developer ID 签名
            if authorities.first(where: { $0.contains("Developer ID Application") }) != nil {
                signatureType = "Developer ID Application"
            } else if authorities.first(where: { $0.contains("Apple Mac OS Application Signing") }) != nil {
                signatureType = "Apple Mac OS Application Signing"
            } else if authorities.first(where: { $0.contains("Apple iPhone OS Application Signing") }) != nil {
                signatureType = "Apple iPhone OS Application Signing"
            } else if authorities.first(where: { $0.contains("Software Signing") }) != nil {
                signatureType = "Apple Software Signing"
            } else {
                signatureType = "signed"
            }
        }

        // 8. Hardened Runtime 标志 + runtime version
        let isRuntime = decodedFlags.contains("runtime")
        let runtimeVersion: String? = {
            guard isRuntime else { return nil }
            // dict["runtime-version"] 是编码后的数字 0xMMmmrr (如 0x1A0200 → 26.2.0)
            if let rvNum = dict["runtime-version"] as? NSNumber {
                let rv = rvNum.uint32Value
                let major = (rv >> 16) & 0xFF
                let minor = (rv >> 8) & 0xFF
                let rev   = rv & 0xFF
                return "\(major).\(minor).\(rev)"
            }
            return "Hardened Runtime"
        }()

        // 9. Hash type
        let hashType: String? = {
            if let algNum = dict["digest-algorithm"] as? NSNumber {
                return Self.algoName(algNum.int32Value)
            }
            return nil
        }()

        let basicStatus = validationStatus(code: code, strict: false)
        let (strictStatus, strictIssues) = strictValidation(code: code, bundleURL: bundleURL)
        let validity = validity(for: basicStatus)
        let distribution = distribution(code: code, state: state, leaf: authorities.first)
        let strictValidity: CodeSignInfo.Validity = isWrappedIOSApp && distribution == .iosAppStore
            && (strictStatus == errSecCSWeakResourceEnvelope || strictStatus == errSecCSWeakResourceRules)
            ? .untested : Self.validity(for: strictStatus)
        let notarization: CodeSignInfo.Notarization = state == .adhoc || distribution == .macAppStore
            || distribution == .iosAppStore || distribution == .appleSystem ? .notApplicable : .unverified

        var contentInfo: CFDictionary?
        let contentStatus = SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSContentInformation), &contentInfo)
        let hasStapledTicket: Bool? = contentStatus == errSecSuccess
            ? (contentInfo as? [String: Any])?[kSecCodeInfoStapledNotarizationTicket as String] is Data
            : nil
        var requirement: SecRequirement?
        var requirementText: CFString?
        if SecCodeCopyDesignatedRequirement(code, [], &requirement) == errSecSuccess, let requirement {
            _ = SecRequirementCopyString(requirement, [], &requirementText)
        }

        // 12. 补充字段: 签名时间 / 总签名数 / 选中签名 / 已签 Info.plist 项数
        let signingTime: String? = {
            if let d = dict["signing-time"] as? Date {
                let f = DateFormatter()
                f.dateFormat = "yyyy-MM-dd HH:mm:ss ZZZ"
                f.locale = Locale(identifier: "en_US_POSIX")
                return f.string(from: d)
            }
            return dict["signing-time"] as? String
        }()
        let totalSignatures = (dict["total-signatures"] as? NSNumber).map { "\($0.intValue)" }
        let chosenSignature = (dict["chosen-signature"] as? NSNumber).map { "\($0.intValue)" }
        let infoPlistEntries = (dict["info-plist"] as? [String: Any]).map { "\($0.count)" }

        // 13. Entitlements (来自 "entitlements-dict" 键)
        var entitlementsRaw: String?
        let entitlements = dict["entitlements-dict"] as? [String: Any]
        if let ent = entitlements {
            // 序列化为 XML plist
            if let data = try? PropertyListSerialization.data(
                fromPropertyList: ent,
                format: .xml,
                options: 0
            ) {
                entitlementsRaw = String(data: data, encoding: .utf8)
            }
        }

        // 13. 合成详情文本
        let detailRaw = synthesizeDetailRaw(
            bundleURL: bundleURL,
            identifier: identifier,
            teamIdentifier: teamIdentifier,
            format: format,
            cdHash: cdHash,
            candidateCDHashFull: candidateCDHashFull,
            flagsHex: flagsHex,
            decodedFlags: decodedFlags,
            runtimeVersion: runtimeVersion,
            signingTime: signingTime,
            totalSignatures: totalSignatures,
            chosenSignature: chosenSignature,
            infoPlistEntries: infoPlistEntries,
            signatureSize: signatureSize,
            platformIdentifier: platformIdentifier,
            source: source,
            hashType: hashType,
            hashChoices: hashChoices,
            signatureType: signatureType,
            authorities: authorities,
            validity: validity,
            notarization: notarization,
            entitlements: entitlements
        )

        return CodeSignInfo(
            state: state,
            validity: validity,
            strictValidity: strictValidity,
            basicStatus: basicStatus,
            strictStatus: strictStatus,
            strictIssues: strictIssues,
            distribution: distribution,
            notarization: notarization,
            hasStapledTicket: hasStapledTicket,
            secureTimestamp: dict[kSecCodeInfoTimestamp as String] as? Date,
            designatedRequirement: requirementText as String?,
            inspectionStatus: nil,
            detailRaw: detailRaw,
            identifier: identifier,
            teamIdentifier: teamIdentifier,
            authorities: authorities,
            certificates: certificates,
            cdHash: cdHash,
            sliceCDHashes: sliceCDHashes(at: bundleURL, architectures: architectures, chosen: cdHash),
            candidateCDHashFull: candidateCDHashFull,
            hashType: hashType,
            hashChoices: hashChoices,
            signatureType: signatureType,
            flags: flagsHex,
            decodedFlags: decodedFlags,
            format: format,
            runtimeVersion: runtimeVersion,
            signingTime: signingTime,
            totalSignatures: totalSignatures,
            chosenSignature: chosenSignature,
            infoPlistEntries: infoPlistEntries,
            signatureSize: signatureSize,
            platformIdentifier: platformIdentifier,
            source: source,
            entitlementsRaw: entitlementsRaw,
            entitlements: entitlements,
            error: nil
        )
    }

    // MARK: - Helpers

    private static func sliceCDHashes(at url: URL, architectures: [ArchitectureReader.ArchInfo],
                                      chosen: String?) -> [UInt64: String] {
        if architectures.count == 1, let first = architectures.first, first.offsetInFat == 0, let chosen {
            return [0: chosen]
        }
        var hashes: [UInt64: String] = [:]
        for arch in architectures {
            let attrs = [kSecCodeAttributeUniversalFileOffset as String: NSNumber(value: arch.offsetInFat)]
            var code: SecStaticCode?
            guard SecStaticCodeCreateWithPathAndAttributes(url as CFURL, [], attrs as CFDictionary, &code) == errSecSuccess,
                  let code else { continue }
            var raw: CFDictionary?
            guard SecCodeCopySigningInformation(code, [], &raw) == errSecSuccess,
                  let hash = (raw as? [String: Any])?[kSecCodeInfoUnique as String] as? Data else { continue }
            hashes[arch.offsetInFat] = hash.map { String(format: "%02x", $0) }.joined()
        }
        return hashes
    }

    private static let CS_ADHOC: UInt32 = 0x00000002

    /// 读取单张证书的 subject / issuer / 有效期 / SHA-256 指纹。
    private static func buildCertificateInfo(_ cert: SecCertificate) -> CodeSignInfo.CertificateInfo {
        let summary: String
        if let s = SecCertificateCopySubjectSummary(cert) {
            summary = s as String
        } else {
            summary = L10n.t(.unknownCert)
        }

        let oids: [CFString] = [
            kSecOIDX509V1ValidityNotBefore,
            kSecOIDX509V1ValidityNotAfter,
            kSecOIDX509V1IssuerName
        ]
        let values = SecCertificateCopyValues(cert, oids as CFArray, nil) as? [String: Any]

        func dateValue(_ oid: CFString) -> Date? {
            guard let entry = values?[oid as String] as? [String: Any],
                  let number = entry[kSecPropertyKeyValue as String] as? NSNumber else { return nil }
            // CFAbsoluteTime: 自 2001-01-01 起的秒数
            return Date(timeIntervalSinceReferenceDate: number.doubleValue)
        }

        func issuerName() -> String? {
            guard let issuer = values?[kSecOIDX509V1IssuerName as String] as? [String: Any],
                  let items = issuer[kSecPropertyKeyValue as String] as? [[String: Any]] else { return nil }
            func component(_ oid: String) -> String? {
                items.first { ($0[kSecPropertyKeyLabel as String] as? String) == oid }?[kSecPropertyKeyValue as String] as? String
            }
            let cn = component("2.5.4.3")
            let org = component("2.5.4.10")
            if let cn, let org { return "\(cn) (\(org))" }
            return cn ?? org
        }

        let digest = SHA256.hash(data: SecCertificateCopyData(cert) as Data)
        let fingerprint = digest.map { String(format: "%02x", $0) }.joined()

        return CodeSignInfo.CertificateInfo(
            summary: summary,
            issuer: issuerName(),
            notBefore: dateValue(kSecOIDX509V1ValidityNotBefore),
            notAfter: dateValue(kSecOIDX509V1ValidityNotAfter),
            sha256: fingerprint
        )
    }

    /// 算法编号 → 名称 (来自 SecCode.h kSecCodeInfoDigestAlgorithm)
    private static func algoName(_ n: Int32) -> String {
        switch n {
        case 1:  return "sha1"
        case 2:  return "sha256"
        case 3:  return "sha256_truncated"
        case 4:  return "sha384"
        default: return "alg=\(n)"
        }
    }

    /// 解码磁盘上的 CodeDirectory 标志，区别于运行进程的动态状态。
    private static func decodeFlags(_ raw: UInt32) -> [String] {
        if raw == 0 { return [] }
        // 位 -> 名称 (按 codesign 工具实际输出顺序排列)
        let knownBits: [(UInt32, String)] = [
            (0x00000001, "host"),
            (0x00000002, "adhoc"),
            (0x00000004, "get-task-allow"),
            (0x00000008, "installer"),
            (0x00000100, "hard"),
            (0x00000200, "kill"),
            (0x00000400, "expires"),
            (0x00000800, "restrict"),
            (0x00001000, "enforcement"),
            (0x00002000, "library-validation"),
            (0x00004000, "check-expires"),
            (0x00010000, "runtime"),
            (0x00020000, "linker-signed"),
            (0x00040000, "entitlements-validated")
        ]
        var out: [String] = []
        var seen = Set<String>()
        let knownMask: UInt32 = knownBits.map { $0.0 }.reduce(0, |)
        for (bit, name) in knownBits {
            if raw & bit != 0, !seen.contains(name) {
                out.append(name)
                seen.insert(name)
            }
        }
        let unknown = raw & ~knownMask
        if unknown != 0 {
            out.append(String(format: "unknown(0x%x)", unknown))
        }
        return out
    }

    /// 有效性验证: SecStaticCodeCheckValidity
    /// 附加 kSecCSCheckAllArchitectures, 对 fat 二进制所有切片(arm64/x86_64)都做校验,
    /// 而非仅校验当前主机架构切片。
    static func validationStatus(code: SecStaticCode, strict: Bool) -> OSStatus {
        SecStaticCodeCheckValidity(code, validationFlags(strict: strict), nil)
    }

    private static func validationFlags(strict: Bool) -> SecCSFlags {
        let validation = strict ? kSecCSStrictValidate | kSecCSCheckNestedCode : kSecCSBasicValidateOnly
        return SecCSFlags(rawValue: validation | kSecCSCheckAllArchitectures)
    }

    private static func strictValidation(code: SecStaticCode, bundleURL: URL) -> (OSStatus, [CodeSignInfo.ValidationIssue]) {
        var error: Unmanaged<CFError>?
        let status = SecStaticCodeCheckValidityWithErrors(code, validationFlags(strict: true), nil, &error)
        guard let error = error?.takeRetainedValue(), status != errSecSuccess,
              let info = CFErrorCopyUserInfo(error) as? [String: Any] else { return (status, []) }

        let roots = [bundleURL.standardizedFileURL.path, bundleURL.resolvingSymlinksInPath().standardizedFileURL.path]
        let rootPrefixes = roots.flatMap { root -> [String] in
            if root.hasPrefix("/var/") { return [root + "/", "/private" + root + "/"] }
            return [root + "/"]
        }
        let keys: [(CFString, CodeSignInfo.ValidationIssue.Kind)] = [
            (kSecCFErrorResourceMissing, .missing), (kSecCFErrorResourceAltered, .altered),
            (kSecCFErrorResourceAdded, .added), (kSecCFErrorResourceSideband, .sideband),
            (kSecCFErrorResourceRecursive, .recursive), (kSecCFErrorPath, .component),
            (kSecCFErrorArchitecture, .architecture)
        ]
        var issues: [CodeSignInfo.ValidationIssue] = []
        for (key, kind) in keys {
            guard let value = info[key as String] else { continue }
            for entry in (value as? [Any]) ?? [value] {
                let text = entry as? String
                let url = (entry as? URL) ?? text.flatMap { $0.hasPrefix("/") ? URL(fileURLWithPath: $0) : nil }
                if let url, url.isFileURL {
                    let path = url.standardizedFileURL.path
                    let relative = rootPrefixes.first { path.hasPrefix($0) }.map { String(path.dropFirst($0.count)) }
                    issues.append(.init(kind: kind, value: relative ?? path, path: relative))
                } else if let text {
                    issues.append(.init(kind: kind, value: text, path: nil))
                }
            }
        }
        var seen: Set<CodeSignInfo.ValidationIssue> = []
        return (status, issues.filter { seen.insert($0).inserted })
    }

    /// 严格验证: 在基础验证之上校验资源封印 (CodeResources)、嵌套代码等。
    /// 资源被篡改/缺失时会失败 (基础验证仍可能通过)。
    static func validity(for status: OSStatus) -> CodeSignInfo.Validity {
        switch status {
        case errSecSuccess: return .valid
        case errSecIO, errSecAuthFailed, errSecNotAvailable, errSecInteractionNotAllowed,
             errSecCSReqUnsupported, errSecCSStaticCodeNotFound: return .untested
        default: return .invalid
        }
    }

    private static func distribution(code: SecStaticCode, state: CodeSignInfo.SignedState,
                                     leaf: String?) -> CodeSignInfo.Distribution {
        guard state == .signed, let leaf else { return .unknown }
        let channel: CodeSignInfo.Distribution
        switch leaf {
        case "macOS Software Signing": channel = .appleSystem
        case "Apple Mac OS Application Signing": channel = .macAppStore
        case "Apple iPhone OS Application Signing": channel = .iosAppStore
        case _ where leaf.hasPrefix("Developer ID Application:"): channel = .devID
        default: return .unknown
        }
        // 分发渠道依赖 Apple 证书链；证书显示名仅用来选择要核对的类别。
        let expression = channel == .appleSystem ? "anchor apple" : "anchor apple generic"
        var requirement: SecRequirement?
        guard SecRequirementCreateWithString(expression as CFString, [], &requirement) == errSecSuccess,
              let requirement else { return .unknown }
        let flags = SecCSFlags(rawValue: kSecCSBasicValidateOnly | kSecCSCheckAllArchitectures)
        return SecStaticCodeCheckValidity(code, flags, requirement) == errSecSuccess ? channel : .unknown
    }

    static func statusDescription(_ status: OSStatus) -> String {
        let message = SecCopyErrorMessageString(status, nil) as String?
        return message.map { "OSStatus \(status): \($0)" } ?? "OSStatus \(status)"
    }

    private static func makeUnavailable(status: OSStatus) -> CodeSignInfo {
        let unsigned = status == errSecCSUnsigned
        let error = unsigned ? nil : statusDescription(status)
        return CodeSignInfo(
            state: unsigned ? .unsigned : .unknown,
            validity: .untested,
            strictValidity: .untested,
            basicStatus: nil,
            strictStatus: nil,
            strictIssues: [],
            distribution: .unknown,
            notarization: unsigned ? .notApplicable : .unverified,
            hasStapledTicket: nil,
            secureTimestamp: nil,
            designatedRequirement: nil,
            inspectionStatus: unsigned ? nil : status,
            detailRaw: error ?? L10n.t(.unsignedDetail),
            identifier: nil,
            teamIdentifier: nil,
            authorities: [],
            certificates: [],
            cdHash: nil,
            sliceCDHashes: [:],
            candidateCDHashFull: nil,
            hashType: nil,
            hashChoices: nil,
            signatureType: nil,
            flags: nil,
            decodedFlags: [],
            format: nil,
            runtimeVersion: nil,
            signingTime: nil,
            totalSignatures: nil,
            chosenSignature: nil,
            infoPlistEntries: nil,
            signatureSize: nil,
            platformIdentifier: nil,
            source: nil,
            entitlementsRaw: nil,
            entitlements: nil,
            error: error
        )
    }

    /// 合成详情文本 (替代 codesign -dvvv 原始输出, 沙盒下 Security 框架重新组织)
    private static func synthesizeDetailRaw(
        bundleURL: URL,
        identifier: String?,
        teamIdentifier: String?,
        format: String?,
        cdHash: String?,
        candidateCDHashFull: String?,
        flagsHex: String?,
        decodedFlags: [String],
        runtimeVersion: String?,
        signingTime: String?,
        totalSignatures: String?,
        chosenSignature: String?,
        infoPlistEntries: String?,
        signatureSize: String?,
        platformIdentifier: String?,
        source: String?,
        hashType: String?,
        hashChoices: String?,
        signatureType: String?,
        authorities: [String],
        validity: CodeSignInfo.Validity,
        notarization: CodeSignInfo.Notarization,
        entitlements: [String: Any]?
    ) -> String {
        var lines: [String] = []
        lines.append("Bundle: \(bundleURL.lastPathComponent)")
        lines.append("Identifier=\(identifier ?? "—")")
        lines.append("TeamIdentifier=\(teamIdentifier ?? "not set")")
        if let fmt = format { lines.append("Format=\(fmt)") }
        if let cdh = cdHash { lines.append("CDHash=\(cdh)") }
        if let cdf = candidateCDHashFull { lines.append("CandidateCDHashFull=\(cdf)") }
        if let ht = hashType { lines.append("Hash type=\(ht)") }
        if let hc = hashChoices { lines.append("Hash choices=\(hc)") }
        if let sig = signatureType { lines.append("Signature=\(sig)") }
        if let sz = signatureSize { lines.append("Signature size=\(sz)") }
        if let fh = flagsHex {
            let decoded = decodedFlags.isEmpty ? "(none)" : "(\(decodedFlags.joined(separator: ",")))"
            lines.append("CodeDirectory flags=\(fh)\(decoded)")
        }
        if let pi = platformIdentifier { lines.append("Platform identifier=\(pi)") }
        if let src = source { lines.append("Source=\(src)") }
        if let rt = runtimeVersion { lines.append("Runtime Version=\(rt)") }
        if let st = signingTime { lines.append("Signing Time=\(st)") }
        if let ts = totalSignatures { lines.append("Total signatures=\(ts)") }
        if let cs = chosenSignature { lines.append("Chosen signature=\(cs)") }
        if let ip = infoPlistEntries { lines.append("Info.plist entries=\(ip)") }
        lines.append("Validity=\(validity.rawValue)")
        lines.append("Notarization=\(notarization.rawValue)")
        if !authorities.isEmpty {
            lines.append("Authority chain:")
            for a in authorities { lines.append("  - \(a)") }
        }
        if let ent = entitlements, !ent.isEmpty {
            lines.append("Entitlements (\(ent.count) keys):")
            for k in ent.keys.sorted() {
                lines.append("  \(k)")
            }
        } else {
            lines.append("Entitlements: none")
        }
        return lines.joined(separator: "\n")
    }
}
