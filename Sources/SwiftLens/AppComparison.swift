import Foundation

// MARK: - 版本对比模型

enum DiffKind: String {
    case unchanged
    case changed
    case added
    case removed
    case unverified
}

/// 一行差异：label 为键名，old/new 为两边的值。
struct DiffItem: Identifiable {
    let id: String
    let label: String
    let oldValue: String?
    let newValue: String?
    let kind: DiffKind

    var hasChange: Bool { kind != .unchanged && kind != .unverified }
}

struct DiffSection: Identifiable {
    let id: String
    let title: String
    let items: [DiffItem]

    var changedCount: Int { items.filter(\.hasChange).count }
}

/// 两个 bundle 是否属于同一软件的判定等级。
enum SoftwareMatchLevel: String {
    case confirmed      // Bundle ID 相同，或多项强证据
    case likely         // 证据足够，可以对比
    case uncertain      // 证据不足，默认拒绝
}

struct SoftwareMatchResult {
    let level: SoftwareMatchLevel
    /// 0...100 的相似度（Bundle ID 相同直接 100）
    let similarity: Int
    let evidence: [String]
    let concerns: [String]
}

/// 两个版本的完整对比结果。
struct AppComparison {
    let old: ComparisonSnapshot
    let new: ComparisonSnapshot
    let match: SoftwareMatchResult
    let sections: [DiffSection]
    let sizeChanges: SizeChanges
    /// 身份证据一般但差异比例过高：提示可能是大版本更新，也可能不是同一软件。
    let caution: Bool

    init(old: ComparisonSnapshot, new: ComparisonSnapshot, match: SoftwareMatchResult, sections: [DiffSection]) {
        self.old = old
        self.new = new
        self.match = match
        self.sections = sections
        self.sizeChanges = SizeChanges(old: old, new: new)
        let metadataSections = sections.filter { $0.id != "files" }
        let total = metadataSections.reduce(0) { $0 + $1.items.count }
        let changed = metadataSections.reduce(0) { $0 + $1.changedCount }
        let ratio = total == 0 ? 0 : Double(changed) / Double(total)
        self.caution = match.level != .confirmed && ratio > 0.7
    }

    var changedCount: Int { sections.reduce(0) { $0 + $1.changedCount } }
    var itemCount: Int { sections.reduce(0) { $0 + $1.items.count } }

    var sizeDelta: Int64 { Int64(new.fileSize) - Int64(old.fileSize) }
    var fileDelta: Int { new.totalFiles - old.totalFiles }

    var highlights: [DiffSection] {
        let identityFields: Set<String> = [
            "CFBundleIdentifier", "LSMinimumSystemVersion", "MinimumOSVersion", "LSMinimumSystemVersionByArchitecture",
            L10n.t(.cmpEffectiveMinimumOS), "TeamIdentifier", L10n.t(.signState),
            L10n.t(.validity), L10n.t(.strictValidation), L10n.t(.distribution), L10n.t(.notarization),
            L10n.t(.stapledTicket), L10n.t(.cmpSandbox), L10n.t(.hardenedRuntime), L10n.t(.libraryValidation)
        ]
        return sections.compactMap { section in
            let changes = section.items.filter(\.hasChange)
            let selected: [DiffItem]
            switch section.id {
            case "identity": selected = changes.filter { identityFields.contains($0.label) }
            case "arch": selected = changes.filter { $0.kind == .added || $0.kind == .removed }
            case "entitlements", "subBundles", "launchAgents", "privacy": selected = changes
            default: return nil
            }
            return selected.isEmpty ? nil : DiffSection(id: section.id, title: section.title, items: selected)
        }
    }

    var unverifiedCount: Int {
        sections.reduce(0) { $0 + $1.items.filter { $0.kind == .unverified }.count }
    }

    var inputsComplete: Bool { old.scanComplete && new.scanComplete }

    struct SizeChanges {
        struct Entry: Identifiable {
            var id: String { path }
            let path: String
            let before: UInt64?
            let after: UInt64?
            var delta: Int64 { Int64(after ?? 0) - Int64(before ?? 0) }
        }

        let growth: [Entry]
        let reductions: [Entry]
        let groups: [Entry]

        init(old: ComparisonSnapshot, new: ComparisonSnapshot) {
            let before = old.comparisonFiles
            let after = new.comparisonFiles
            var changes: [Entry] = []
            for path in Set(before.keys).union(after.keys) {
                let left = before[path]?.size
                let right = after[path]?.size
                guard left != nil || old.scanComplete,
                      right != nil || new.scanComplete,
                      (left ?? 0) != (right ?? 0) else { continue }
                changes.append(.init(path: path, before: left, after: right))
            }
            changes.sort { lhs, rhs in lhs.delta == rhs.delta ? lhs.path < rhs.path : lhs.delta > rhs.delta }
            growth = Array(changes.prefix(while: { $0.delta > 0 }).prefix(10))
            reductions = Array(changes.sorted {
                $0.delta == $1.delta ? $0.path < $1.path : $0.delta < $1.delta
            }.prefix(while: { $0.delta < 0 }).prefix(10))

            let oldGroups = Dictionary(uniqueKeysWithValues: old.sizeBreakdown.map { ($0.name, $0.size) })
            let newGroups = Dictionary(uniqueKeysWithValues: new.sizeBreakdown.map { ($0.name, $0.size) })
            groups = Set(oldGroups.keys).union(newGroups.keys).map {
                Entry(path: $0, before: oldGroups[$0], after: newGroups[$0])
            }.filter { $0.delta != 0 }.sorted {
                abs($0.delta) == abs($1.delta) ? $0.path < $1.path : abs($0.delta) > abs($1.delta)
            }
        }
    }

    func report(asJSON: Bool, manuallyConfirmed: Bool) -> String? {
        func version(_ info: ComparisonSnapshot) -> [String: Any] {
            ["name": info.name,
             "bundleIdentifier": info.bundleIdentifier as Any? ?? NSNull(),
             "version": info.bundleShortVersion as Any? ?? NSNull(),
             "build": info.bundleVersion as Any? ?? NSNull()]
        }
        let reported = sections.filter { $0.items.contains { $0.kind != .unchanged } }
        if asJSON {
            let payload: [String: Any] = [
                "formatVersion": 1, "old": version(old), "new": version(new),
                "identityMatch": match.level.rawValue, "manuallyConfirmed": manuallyConfirmed,
                "bundleScanComplete": inputsComplete, "sizeDelta": sizeDelta, "fileCountDelta": fileDelta,
                "changedCount": changedCount, "unverifiedCount": unverifiedCount,
                "sections": reported.map { section in
                    ["id": section.id, "title": section.title,
                     "items": section.items.filter { $0.kind != .unchanged }.map { item in
                        ["id": item.id, "label": item.label, "kind": item.kind.rawValue,
                         "oldDisplayValue": item.oldValue as Any? ?? NSNull(),
                         "newDisplayValue": item.newValue as Any? ?? NSNull()]
                     }]
                }
            ]
            guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys]) else { return nil }
            return String(data: data, encoding: .utf8)
        }

        func escaped(_ value: String) -> String {
            let specials = CharacterSet(charactersIn: "\\`*_{}[]()<>#+-.!|~&")
            return value.components(separatedBy: .newlines).joined(separator: " ").unicodeScalars.map {
                specials.contains($0) ? "\\\($0)" : String($0)
            }.joined()
        }
        func description(_ info: ComparisonSnapshot) -> String {
            [info.name, info.bundleShortVersion, info.bundleVersion.map { "(\($0))" }, info.bundleIdentifier]
                .compactMap { $0 }.map(escaped).joined(separator: " · ")
        }
        var lines = ["# \(L10n.t(.compareWindowTitle))", "", "\(description(old)) → \(description(new))", "",
                     "- \(L10n.t(.cmpDifferences)): \(changedCount)",
                     "- \(L10n.t(.cmpUnverifiedCount)): \(unverifiedCount)",
                     "- \(L10n.t(.cmpSizeDelta)): \(sizeDelta) \(L10n.t(.bytesUnit))"]
        if !inputsComplete { lines.append("- \(L10n.t(.bundleScanIncomplete))") }
        if manuallyConfirmed { lines.append("- \(L10n.t(.cmpForced))") }
        for section in reported {
            lines += ["", "## \(escaped(section.title))", ""]
            for item in section.items where item.kind != .unchanged {
                let label = item.kind == .unverified ? "\(item.label) (\(L10n.t(.cmpContentUnverified)))" : item.label
                lines.append("- **\(escaped(label))**: \(escaped(item.oldValue ?? "—")) → \(escaped(item.newValue ?? "—"))")
            }
        }
        return lines.joined(separator: "\n") + "\n"
    }
}

enum AppComparator {

    // MARK: 入口
    static func compare(old: ComparisonSnapshot, new: ComparisonSnapshot) -> AppComparison {
        let match = evaluateMatch(old: old, new: new)
        var sections: [DiffSection] = []
        sections.append(identitySection(old: old, new: new))
        sections.append(structureSection(old: old, new: new))
        sections.append(sizeSection(old: old, new: new))
        sections.append(architectureSection(old: old, new: new))
        sections.append(dependencySection(old: old, new: new))
        sections.append(subBundleSection(old: old, new: new))
        sections.append(entitlementsSection(old: old, new: new))
        sections.append(plistSection(old: old, new: new))
        sections.append(documentTypeSection(old: old, new: new))
        sections.append(urlSchemeSection(old: old, new: new))
        sections.append(privacySection(old: old, new: new))
        sections.append(launchAgentSection(old: old, new: new))
        sections.append(fileSection(old: old, new: new))
        return AppComparison(old: old, new: new, match: match, sections: sections)
    }

    // MARK: 同一软件判定

    static func evaluateMatch(old: ComparisonSnapshot, new: ComparisonSnapshot) -> SoftwareMatchResult {
        var evidence: [String] = []
        var concerns: [String] = []
        var score = 0

        let oldBID = clean(old.bundleIdentifier)?.lowercased()
        let newBID = clean(new.bundleIdentifier)?.lowercased()
        let bundleIDSame = oldBID != nil && oldBID == newBID

        let oldTeam = clean(old.signature.teamIdentifier)
        let newTeam = clean(new.signature.teamIdentifier)
        let teamSame = oldTeam != nil && oldTeam == newTeam

        let oldName = normalizedName(old.name)
        let newName = normalizedName(new.name)
        let nameSame = !oldName.isEmpty && oldName == newName
        let nameSimilarity = tokenSimilarity(oldName, newName)

        let oldExec = clean(old.executableName)?.lowercased()
        let newExec = clean(new.executableName)?.lowercased()
        let execSame = oldExec != nil && oldExec == newExec

        let oldCert = old.signature.leafSHA256
        let newCert = new.signature.leafSHA256
        let certSame = oldCert != nil && oldCert == newCert
        let teamsConflict = oldTeam != nil && newTeam != nil && !teamSame
        let distributionConflict = old.signature.distribution != .unknown && new.signature.distribution != .unknown
            && old.signature.distribution != new.signature.distribution
        let signedIDSame = old.signature.validity == .valid && new.signature.validity == .valid
            && old.signature.identifier != nil && old.signature.identifier == new.signature.identifier
        let genericExecutables: Set<String> = ["app", "application", "launcher", "main", "run", "start", "electron", "java", "python", "executable", "bootstrap"]
        let distinctiveExecutable = execSame && oldExec.map { !genericExecutables.contains($0) } == true

        let structure = structureOverlap(old: old, new: new)

        if bundleIDSame {
            score = 100
            evidence.append(L10n.t(.cmpEvidenceBundleID))
        } else {
            concerns.append(L10n.t(.cmpConcernBundleID))
        }

        if teamSame {
            score += 20
            evidence.append(L10n.t(.cmpEvidenceTeam))
        } else if oldTeam != nil || newTeam != nil {
            concerns.append(L10n.t(.cmpConcernTeam))
        }
        if distributionConflict { concerns.append(L10n.t(.cmpConcernDistribution)) }

        if nameSame {
            score += 25
            evidence.append(L10n.t(.cmpEvidenceName))
        } else if nameSimilarity >= 0.6 {
            score += 12
            evidence.append(L10n.t(.cmpEvidenceNameSimilar))
        } else {
            concerns.append(L10n.t(.cmpConcernName))
        }

        if distinctiveExecutable {
            score += 25
            evidence.append(L10n.t(.cmpEvidenceExec))
        } else if !execSame {
            concerns.append(L10n.t(.cmpConcernExec))
        }

        if certSame {
            score += 10
            evidence.append(L10n.t(.cmpEvidenceCert))
        }

        if structure.common >= 2 && structure.ratio >= 0.6 {
            score += 15
            evidence.append(L10n.t(.cmpEvidenceStructure))
        } else if structure.common >= 1 && structure.ratio >= 0.3 {
            score += 6
        } else if structure.common == 0 && !structure.emptyOnBothSides {
            concerns.append(L10n.t(.cmpConcernStructure))
        }

        if old.signature.state == .unsigned || new.signature.state == .unsigned
            || old.signature.state == .adhoc || new.signature.state == .adhoc {
            concerns.append(L10n.t(.cmpConcernSigning))
        }

        score = min(bundleIDSame ? 100 : 95, score)
        let level: SoftwareMatchLevel
        if teamsConflict {
            score = min(score, 49)
            level = .uncertain
        } else if !distributionConflict && (bundleIDSame || (score >= 50 && (nameSame || distinctiveExecutable)) || (signedIDSame && certSame)) {
            level = .confirmed
        } else if bundleIDSame || distinctiveExecutable || (score >= 35 && (nameSame || structure.common > 0)) {
            level = .likely
        } else {
            level = .uncertain
        }
        return SoftwareMatchResult(level: level, similarity: score,
                                   evidence: evidence, concerns: concerns)
    }

    /// 内嵌结构重合度：子 bundle / 依赖 / 隐私清单 / 启动项路径的 Jaccard 系数。
    private static func structureOverlap(old: ComparisonSnapshot, new: ComparisonSnapshot)
        -> (ratio: Double, common: Int, emptyOnBothSides: Bool) {
        let a = notablePaths(old)
        let b = notablePaths(new)
        if a.isEmpty && b.isEmpty { return (0, 0, true) }
        let inter = a.intersection(b)
        let union = a.union(b)
        guard !union.isEmpty else { return (0, 0, true) }
        return (Double(inter.count) / Double(union.count), inter.count, false)
    }

    private static func notablePaths(_ info: ComparisonSnapshot) -> Set<String> {
        var set = Set<String>()
        for sub in info.subBundles {
            set.insert("sub:" + sub.relativePath.lowercased())
        }
        for dep in info.dependencies?.entries ?? [] where dep.status != .system {
            set.insert("dep:" + (dep.path as NSString).lastPathComponent.lowercased())
        }
        for manifest in info.privacyManifests where manifest.path != "Contents/Resources/PrivacyInfo.xcprivacy"
            && manifest.path != "PrivacyInfo.xcprivacy" {
            set.insert("privacy:" + manifest.path.lowercased())
        }
        for agent in info.launchAgents {
            set.insert("agent:" + agent.relativePath.lowercased())
        }
        return set
    }

    private static func normalizedName(_ s: String) -> String {
        s.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    private static func tokenSimilarity(_ a: String, _ b: String) -> Double {
        guard !a.isEmpty, !b.isEmpty else { return 0 }
        let sa = Set(zip(a, a.dropFirst()).map { String([$0, $1]) })
        let sb = Set(zip(b, b.dropFirst()).map { String([$0, $1]) })
        let inter = sa.intersection(sb).count
        let union = sa.union(sb).count
        return union == 0 ? 0 : Double(inter) / Double(union)
    }

    // MARK: 各分区

    private static func identitySection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        var items: [DiffItem] = []
        items.append(row("CFBundleDisplayName", clean(old.displayName), clean(new.displayName)))
        items.append(row("CFBundleName", clean(old.bundleName), clean(new.bundleName)))
        items.append(row("CFBundleIdentifier", clean(old.bundleIdentifier), clean(new.bundleIdentifier)))
        items.append(row("CFBundleShortVersionString",
                         clean(old.bundleShortVersion), clean(new.bundleShortVersion)))
        items.append(row("CFBundleVersion", clean(old.bundleVersion), clean(new.bundleVersion)))
        items.append(row("CFBundleExecutable", clean(old.executableName), clean(new.executableName)))
        items.append(row("LSApplicationCategoryType",
                         clean(old.applicationCategoryType), clean(new.applicationCategoryType)))
        let oldPlist = old.rawInfoPlist
        let newPlist = new.rawInfoPlist
        let oldMac = clean(oldPlist["LSMinimumSystemVersion"] as? String)
        let newMac = clean(newPlist["LSMinimumSystemVersion"] as? String)
        let oldIOS = clean(oldPlist["MinimumOSVersion"] as? String)
        let newIOS = clean(newPlist["MinimumOSVersion"] as? String)
        items.append(row("LSMinimumSystemVersion", oldMac, newMac))
        items.append(row("MinimumOSVersion", oldIOS, newIOS))
        let oldByArch = oldPlist["LSMinimumSystemVersionByArchitecture"] as? [String: String]
        let newByArch = newPlist["LSMinimumSystemVersionByArchitecture"] as? [String: String]
        items.append(row("LSMinimumSystemVersionByArchitecture", oldByArch.map(InfoPlistParser.comparisonDisplay),
                         newByArch.map(InfoPlistParser.comparisonDisplay)))
        if (oldMac == nil && oldIOS == nil) || (newMac == nil && newIOS == nil) {
            items.append(row(L10n.t(.cmpEffectiveMinimumOS), clean(old.minimumOSVersion), clean(new.minimumOSVersion)))
        }
        items.append(row("DTSDKName", clean(old.sdkVersion), clean(new.sdkVersion)))
        items.append(row("TeamIdentifier",
                          clean(old.signature.teamIdentifier), clean(new.signature.teamIdentifier)))
        items.append(row(L10n.t(.signState),
                          old.signature.state.localizedName, new.signature.state.localizedName))
        items.append(row(L10n.t(.validity),
                          old.signature.validity.localizedName, new.signature.validity.localizedName))
        items.append(row(L10n.t(.strictValidation),
                          old.signature.strictValidity.strictName, new.signature.strictValidity.strictName))
        items.append(row(L10n.t(.notarization),
                          old.signature.notarization.localizedName, new.signature.notarization.localizedName))
        items.append(row(L10n.t(.distribution),
                          old.signature.distribution.localizedName, new.signature.distribution.localizedName))
        items.append(row(L10n.t(.stapledTicket), old.signature.hasStapledTicket.map(yesNo), new.signature.hasStapledTicket.map(yesNo)))
        items.append(row(L10n.t(.cmpSandbox), old.signature.isSandboxed.map(yesNo), new.signature.isSandboxed.map(yesNo)))
        items.append(row(L10n.t(.hardenedRuntime),
                          yesNo(old.signature.hasHardenedRuntime), yesNo(new.signature.hasHardenedRuntime)))
        items.append(row(L10n.t(.libraryValidation),
                          old.signature.hasLibraryValidation.map(yesNo), new.signature.hasLibraryValidation.map(yesNo)))
        items.append(row(L10n.t(.masReceipt), yesNo(old.hasMASReceipt), yesNo(new.hasMASReceipt)))
        return DiffSection(id: "identity", title: L10n.t(.cmpIdentity), items: items)
    }

    private static func structureSection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        let oldRoles = old.roles
        let newRoles = new.roles
        var items: [DiffItem] = []
        for role in BundleRole.allCases {
            let o = oldRoles.contains(role)
            let n = newRoles.contains(role)
            guard o || n else { continue }
            items.append(item(label: role.title,
                              old: o ? role.pattern : nil,
                              new: n ? role.pattern : nil))
        }
        return DiffSection(id: "structure", title: L10n.t(.cmpStructure), items: items)
    }

    private static func sizeSection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        var items: [DiffItem] = []
        items.append(sizeItem(label: L10n.t(.totalSize), old: old.fileSize, new: new.fileSize))
        items.append(row(L10n.t(.cmpFileCount),
                         "\(old.totalFiles)", "\(new.totalFiles)"))

        let oldMap = Dictionary(uniqueKeysWithValues: old.sizeBreakdown.map { ($0.name, $0.size) })
        let newMap = Dictionary(uniqueKeysWithValues: new.sizeBreakdown.map { ($0.name, $0.size) })
        let names = Set(oldMap.keys).union(newMap.keys).sorted { lhs, rhs in
            let left = max(oldMap[lhs] ?? 0, newMap[lhs] ?? 0)
            let right = max(oldMap[rhs] ?? 0, newMap[rhs] ?? 0)
            return left == right ? lhs < rhs : left > right
        }
        for name in names {
            let o = oldMap[name]
            let n = newMap[name]
            items.append(sizeItem(label: name, old: o, new: n))
        }
        return DiffSection(id: "size", title: L10n.t(.cmpSize), items: items)
    }

    private static func architectureSection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        let oldMap = Dictionary(grouping: old.architectures, by: \.name)
        let newMap = Dictionary(grouping: new.architectures, by: \.name)
        let names = Array(Set(oldMap.keys).union(newMap.keys)).sorted()
        var items: [DiffItem] = []
        for name in names {
            func describe(_ slices: [ArchitectureReader.ArchInfo]) -> String {
                slices.map { slice in
                    let builds = slice.builds.map { "\($0.platform): minos \($0.minOS ?? "—"), SDK \($0.sdk ?? "—")" }
                    return (builds + ["\(slice.fileSize) \(L10n.t(.bytesUnit))", slice.uuid?.uuidString].compactMap { $0 }).joined(separator: " · ")
                }.joined(separator: "\n")
            }
            let o = oldMap[name].map(describe)
            let n = newMap[name].map(describe)
            items.append(item(label: name, old: o, new: n))
        }
        return DiffSection(id: "arch", title: L10n.t(.architectures), items: items)
    }

    private static func dependencySection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        let oldMap = Dictionary(uniqueKeysWithValues:
            (old.dependencies?.entries ?? []).map { ($0.path, $0) })
        let newMap = Dictionary(uniqueKeysWithValues:
            (new.dependencies?.entries ?? []).map { ($0.path, $0) })
        let paths = Array(Set(oldMap.keys).union(newMap.keys)).sorted()
        var items: [DiffItem] = []
        for path in paths {
            items.append(item(label: path,
                              old: oldMap[path].map(depValue), new: newMap[path].map(depValue)))
        }
        let oldPaths = Dictionary(grouping: old.dependencies?.runPaths ?? [], by: \.architecture)
        let newPaths = Dictionary(grouping: new.dependencies?.runPaths ?? [], by: \.architecture)
        for arch in Set(oldPaths.keys).union(newPaths.keys).sorted() {
            items.append(item(label: "RPATH · \(arch)",
                              old: oldPaths[arch]?.flatMap(\.paths).joined(separator: "\n"),
                              new: newPaths[arch]?.flatMap(\.paths).joined(separator: "\n")))
        }
        return DiffSection(id: "deps", title: L10n.t(.dependencies), items: items)
    }

    private static func subBundleSection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        let oldMap = Dictionary(uniqueKeysWithValues: old.subBundles.map { ($0.relativePath, $0) })
        let newMap = Dictionary(uniqueKeysWithValues: new.subBundles.map { ($0.relativePath, $0) })
        let paths = Array(Set(oldMap.keys).union(newMap.keys)).sorted()
        var items: [DiffItem] = []
        for path in paths {
            items.append(item(label: path,
                              old: oldMap[path].map(subValue),
                              new: newMap[path].map(subValue)))
        }
        return DiffSection(id: "subBundles", title: L10n.t(.subBundles), items: items)
    }

    private static func entitlementsSection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        return flatSection(id: "entitlements", title: L10n.t(.entitlements),
                           old: old.entitlements, new: new.entitlements)
    }

    private static func plistSection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        flatSection(id: "plist", title: L10n.t(.cmpPlist),
                    old: old.rawInfoPlist, new: new.rawInfoPlist)
    }

    private static func documentTypeSection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        let oldMap = docTypeMap(old.documentTypes)
        let newMap = docTypeMap(new.documentTypes)
        var items: [DiffItem] = []
        for key in Set(oldMap.keys).union(newMap.keys).sorted() {
            items.append(item(label: key, old: oldMap[key], new: newMap[key]))
        }
        return DiffSection(id: "docTypes", title: L10n.t(.documentTypes), items: items)
    }

    private static func urlSchemeSection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        func declarations(_ info: ComparisonSnapshot) -> [String: [String]] {
            var groups: [String: [String]] = [:]
            for type in info.urlTypes {
                let details = [type.name.map { "CFBundleURLName: \($0)" }, type.role.map { "CFBundleTypeRole: \($0)" }]
                    .compactMap { $0 }.joined(separator: " · ")
                for scheme in type.schemes { groups[scheme, default: []].append(details.isEmpty ? "✓" : details) }
            }
            return groups
        }
        let oldValues = declarations(old)
        let newValues = declarations(new)
        var items: [DiffItem] = []
        for scheme in Set(oldValues.keys).union(newValues.keys).sorted() {
            items.append(item(label: scheme,
                              old: oldValues[scheme]?.sorted().joined(separator: "\n"),
                              new: newValues[scheme]?.sorted().joined(separator: "\n")))
        }
        return DiffSection(id: "urlSchemes", title: L10n.t(.urlSchemes), items: items)
    }

    private static func privacySection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        let oldMap = Dictionary(uniqueKeysWithValues: old.privacyManifests.map { ($0.path, $0) })
        let newMap = Dictionary(uniqueKeysWithValues: new.privacyManifests.map { ($0.path, $0) })
        var items: [DiffItem] = []
        for path in Set(oldMap.keys).union(newMap.keys).sorted() {
            items.append(item(label: path,
                              old: oldMap[path].map(manifestValue),
                              new: newMap[path].map(manifestValue)))
        }
        let oldDescriptions = PrivacyReader.parse(from: old.rawInfoPlist)
        let newDescriptions = PrivacyReader.parse(from: new.rawInfoPlist)
        let oldKeys = Dictionary(uniqueKeysWithValues: oldDescriptions.map { ($0.key, $0.description) })
        let newKeys = Dictionary(uniqueKeysWithValues: newDescriptions.map { ($0.key, $0.description) })
        for key in Set(oldKeys.keys).union(newKeys.keys).sorted() {
            items.append(item(label: key, old: oldKeys[key], new: newKeys[key]))
        }
        return DiffSection(id: "privacy", title: L10n.t(.privacyManifests), items: items)
    }

    private static func launchAgentSection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        func details(_ item: ComparisonSnapshot.LaunchItem) -> String {
            let rows = item.configurationRows.map { "\($0.0): \($0.1)" }
            return ([item.label] + rows + (item.plist == nil ? [L10n.t(.unreadablePlaceholder)] : [])).joined(separator: "\n")
        }
        let oldMap = Dictionary(uniqueKeysWithValues: old.launchAgents.map { ($0.relativePath, details($0)) })
        let newMap = Dictionary(uniqueKeysWithValues: new.launchAgents.map { ($0.relativePath, details($0)) })
        var items: [DiffItem] = []
        for path in Set(oldMap.keys).union(newMap.keys).sorted() {
            items.append(item(label: path, old: oldMap[path], new: newMap[path]))
        }
        return DiffSection(id: "launchAgents", title: L10n.t(.launchAgents), items: items)
    }

    private static func fileSection(old: ComparisonSnapshot, new: ComparisonSnapshot) -> DiffSection {
        let before = old.comparisonFiles
        let after = new.comparisonFiles
        func display(_ file: BundleFileSnapshot) -> String {
            let size = "\(file.size) \(L10n.t(.bytesUnit))"
            switch file.kind {
            case .file(let hash): return "\(size) · \(hash.map { "SHA-256: \($0)" } ?? L10n.t(.cmpContentUnverified))"
            case .symbolicLink(let target): return target.map { "↗ \($0)" } ?? L10n.t(.cmpContentUnverified)
            case .other: return "\(size) · \(L10n.t(.cmpContentUnverified))"
            }
        }
        let items = Set(before.keys).union(after.keys).sorted().map { path in
            let left = before[path]
            let right = after[path]
            let oldDisplay = left.map(display)
            let newDisplay = right.map(display)
            let uncertainPresence = (left == nil && !old.scanComplete) || (right == nil && !new.scanComplete)
            let uncertainContents = left != nil && right != nil && left?.size == right?.size
                && (left?.contentKnown != true || right?.contentKnown != true)
            if uncertainPresence || uncertainContents {
                return DiffItem(id: path, label: path, oldValue: oldDisplay, newValue: newDisplay, kind: .unverified)
            }
            return item(label: path, old: oldDisplay, new: newDisplay, equal: left == right)
        }
        return DiffSection(id: "files", title: L10n.t(.cmpBundleFiles), items: items)
    }

    // MARK: 辅助

    private static func flatSection(id: String, title: String,
                                    old: [String: Any], new: [String: Any]) -> DiffSection {
        let oldMap = InfoPlistParser.comparisonValues(old)
        let newMap = InfoPlistParser.comparisonValues(new)
        let items = Set(oldMap.keys).union(newMap.keys).map { key in
            let before = oldMap[key]
            let after = newMap[key]
            func serialized(_ value: Any) -> Data? {
                try? PropertyListSerialization.data(fromPropertyList: [value], format: .binary, options: 0)
            }
            let equal = before.flatMap(serialized) == after.flatMap(serialized)
            return item(label: InfoPlistParser.comparisonLabel(key),
                        old: before.map(InfoPlistParser.comparisonDisplay),
                        new: after.map(InfoPlistParser.comparisonDisplay), equal: equal)
        }.sorted { $0.label < $1.label }
        return DiffSection(id: id, title: title, items: items)
    }

    private static func sizeItem(label: String, old: UInt64?, new: UInt64?) -> DiffItem {
        func display(_ size: UInt64) -> String {
            let human = ByteSize.string(size)
            guard size >= 1_000 else { return human }
            return "\(human) (\(size) \(L10n.t(.bytesUnit)))"
        }
        return item(label: label, old: old.map(display), new: new.map(display), equal: old == new)
    }

    private static func docTypeMap(_ types: [[String: Any]]) -> [String: String] {
        var map: [String: String] = [:]
        var seen: [String: Int] = [:]
        for type in types {
            let baseName = (type["CFBundleTypeName"] as? String)
                ?? (type["CFBundleTypeRole"] as? String)
                ?? "CFBundleDocumentTypes"
            let count = (seen[baseName] ?? 0) + 1
            seen[baseName] = count
            let key = count == 1 ? baseName : "\(baseName) #\(count)"
            var parts: [String] = []
            if let exts = type["CFBundleTypeExtensions"] as? [String], !exts.isEmpty {
                parts.append(exts.joined(separator: ", "))
            }
            if let utis = type["LSItemContentTypes"] as? [String], !utis.isEmpty {
                parts.append(utis.joined(separator: ", "))
            }
            if let role = type["CFBundleTypeRole"] as? String {
                parts.append(role)
            }
            for field in ["LSHandlerRank", "CFBundleTypeIconFile", "LSTypeIsPackage"] {
                if let value = type[field] { parts.append("\(field): \(InfoPlistParser.describe(value))") }
            }
            map[key] = parts.joined(separator: " · ")
        }
        return map
    }

    private static func depValue(_ entry: DependencyInfo.Entry) -> String {
        entry.references.map { reference in
            var parts = [reference.architecture, reference.kind.rawValue, L10n.t(reference.status.label)]
            if let version = reference.currentVersion { parts.append("\(L10n.t(.dylibCurrentVersion)): \(version)") }
            if let version = reference.compatibilityVersion { parts.append("\(L10n.t(.dylibCompatibilityVersion)): \(version)") }
            if let rpath = reference.matchedRPath { parts.append("RPATH: \(rpath)") }
            if let path = reference.resolvedPath { parts.append(path) }
            return parts.joined(separator: " · ")
        }.sorted().joined(separator: "\n")
    }

    private static func subValue(_ sub: SubBundle) -> String {
        var parts: [String] = []
        if let id = sub.bundleIdentifier { parts.append(id) }
        if let version = sub.shortVersion { parts.append("CFBundleShortVersionString: \(version)") }
        if let build = sub.buildVersion { parts.append("CFBundleVersion: \(build)") }
        parts.append(sub.signatureState.localizedName)
        parts.append(sub.validity.localizedName)
        parts.append(sub.strictValidity.strictName)
        if let runtime = sub.runtimeVersion { parts.append(runtime) }
        if let identifier = sub.extensionPoint { parts.append(identifier) }
        if let executable = sub.executableName { parts.append(executable) }
        if let principalClass = sub.principalClass { parts.append(principalClass) }
        if let serviceType = sub.xpcServiceType { parts.append(serviceType) }
        if let runLoop = sub.xpcRunLoopType { parts.append(runLoop) }
        if !sub.architectures.isEmpty {
            parts.append(sub.architectures.joined(separator: ", "))
        }
        if let team = sub.teamIdentifier, !team.isEmpty {
            parts.append("Team \(team)")
        }
        return parts.joined(separator: " · ")
    }

    private static func manifestValue(_ manifest: PrivacyManifest) -> String {
        var parts: [String] = []
        if !manifest.accessedAPIs.isEmpty {
            parts.append("\(L10n.t(.privacyAccessedAPIs)): "
                 + manifest.accessedAPIs.map { "\($0.type): \($0.reasons.sorted().joined(separator: ", "))" }.sorted().joined(separator: " · "))
        }
        if let tracking = manifest.tracking {
            parts.append("\(L10n.t(.privacyTracking)): \(yesNo(tracking))")
        }
        if !manifest.trackingDomains.isEmpty {
            parts.append("\(L10n.t(.privacyTrackingDomains)): "
                + manifest.trackingDomains.joined(separator: ", "))
        }
        if !manifest.collectedData.isEmpty {
            parts.append("\(L10n.t(.privacyCollectedData)):\n"
                + manifest.collectedDataDetails.map { "\($0.type) — \($0.detail)" }.sorted().joined(separator: "\n"))
        }
        return parts.isEmpty ? "{}" : parts.joined(separator: " · ")
    }

    private static func row(_ label: String, _ old: String?, _ new: String?) -> DiffItem {
        item(label: label, old: old, new: new)
    }

    private static func item(label: String, old o: String?, new n: String?, equal: Bool? = nil) -> DiffItem {
        let kind: DiffKind
        switch (o, n) {
        case (nil, nil):   kind = .unchanged
        case (nil, _):     kind = .added
        case (_, nil):     kind = .removed
        case let (o?, n?): kind = (equal ?? (o == n)) ? .unchanged : .changed
        }
        return DiffItem(id: label, label: label, oldValue: o, newValue: n, kind: kind)
    }

    private static func clean(_ s: String?) -> String? {
        guard let s else { return nil }
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func yesNo(_ value: Bool) -> String { value ? "YES" : "NO" }
}
