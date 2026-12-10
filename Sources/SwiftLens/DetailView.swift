import SwiftUI
import AppKit

/// 详情面板：以分区形式展示 .app 信息。
struct DetailView: View {
    let info: AppInfo
    let twoColumnReport: Bool
    @EnvironmentObject private var appState: AppState
    @State private var searchText: String = ""
    @State private var searchDestination: DetailAnchor?
    @State private var selectedComponent: SubBundle?
    @FocusState private var searchFocused: Bool

    /// 顶部状态对应的目标位置锚点。
    private enum DetailAnchor: Hashable {
        case icon, basic, runtime, dependencies, privacyManifests, launchItems, sizeBreakdown, rawPlist, fileTree
        case architectures
        case quarantine
        case codeSign
        case entitlements
        case privacy
        case ats
        case subBundles
    }

    /// 顶部「架构」徽标：空 → [未知]；单 → [名字]；多切片 → [Universal] [a] [b] ... 多个独立 badge
    @ViewBuilder
    private func archBadges(proxy: ScrollViewProxy) -> some View {
        if info.architectures.isEmpty {
            Button {
                withAnimation { proxy.scrollTo(DetailAnchor.architectures, anchor: .top) }
            } label: { Badge(text: L10n.t(.unknownArch), color: .blue) }
                .buttonStyle(.plain).help(L10n.t(.goArchSection))
        } else if info.architectures.count == 1 {
            Button {
                withAnimation { proxy.scrollTo(DetailAnchor.architectures, anchor: .top) }
            } label: { Badge(text: info.architectures.first!.name, color: .blue) }
                .buttonStyle(.plain).help(L10n.t(.goArchSection))
        } else {
            Button {
                withAnimation { proxy.scrollTo(DetailAnchor.architectures, anchor: .top) }
            } label: { Badge(text: "Universal", color: .blue) }
                .buttonStyle(.plain).help(L10n.t(.goArchSection))
            ForEach(Array(info.architectures.enumerated()), id: \.offset) { _, arch in
                Button {
                    withAnimation { proxy.scrollTo(DetailAnchor.architectures, anchor: .top) }
                } label: { Badge(text: arch.name, color: .blue.opacity(0.85)) }
                    .buttonStyle(.plain).help(L10n.t(.goArchSection))
            }
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerSection(proxy: proxy)
                    searchBar
                    if searchQuery.isEmpty {
                        sectionNavigation(proxy: proxy)
                        iconSection.id(DetailAnchor.icon)
                        reportSections
                    } else {
                        searchResultsSection
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle(info.displayName ?? info.bundleName ?? info.bundleURL.lastPathComponent)
            .sheet(item: $selectedComponent) { component in
                componentInspector(component)
            }
            .onReceive(NotificationCenter.default.publisher(for: .focusSearch)) { _ in
                searchFocused = true
            }
            .onChange(of: searchDestination) { _, target in
                guard let target else { return }
                withAnimation { proxy.scrollTo(target, anchor: .top) }
                searchDestination = nil
            }
        }
    }

    private func sectionNavigation(proxy: ScrollViewProxy) -> some View {
        Menu {
            if appState.showFileTree { sectionLink(.bundleTree, to: .fileTree, proxy: proxy) }
            sectionLink(.iconTitle, to: .icon, proxy: proxy)
            sectionLink(.basicInfo, to: .basic, proxy: proxy)
            sectionLink(.runtime, to: .runtime, proxy: proxy)
            sectionLink(.architectures, to: .architectures, proxy: proxy)
            sectionLink(.dependencies, to: .dependencies, proxy: proxy)
            sectionLink(.codeSigning, to: .codeSign, proxy: proxy)
            sectionLink(.entitlements, to: .entitlements, proxy: proxy)
            sectionLink(.privacyManifests, to: .privacyManifests, proxy: proxy)
            sectionLink(.subBundles, to: .subBundles, proxy: proxy)
            sectionLink(.launchAgents, to: .launchItems, proxy: proxy)
            sectionLink(.sizeBreakdown, to: .sizeBreakdown, proxy: proxy)
            sectionLink(.rawPlist, to: .rawPlist, proxy: proxy)
        } label: {
            Label(L10n.t(.jumpToSection), systemImage: "list.bullet")
        }
        .fixedSize()
    }

    private func sectionLink(_ title: L10n.Key, to anchor: DetailAnchor, proxy: ScrollViewProxy) -> some View {
        Button(L10n.t(title)) { withAnimation { proxy.scrollTo(anchor, anchor: .top) } }
    }

    private var reportSections: some View {
        let layout = twoColumnReport
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
        return layout {
            VStack(alignment: .leading, spacing: 16) {
                if appState.showFileTree { bundleTreeSection.id(DetailAnchor.fileTree) }
                basicSection.id(DetailAnchor.basic)
                runtimeSection.id(DetailAnchor.runtime)
                CompatibilitySection(info: info)
                architecturesSection.id(DetailAnchor.architectures)
                dependenciesSection.id(DetailAnchor.dependencies)
                documentTypesSection
                urlSchemesSection
                privacySection.id(DetailAnchor.privacy)
                privacyManifestsSection.id(DetailAnchor.privacyManifests)
                atsSection.id(DetailAnchor.ats)
                quarantineSection.id(DetailAnchor.quarantine)
                xattrsSection
            }
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 16) {
                codeSignSection.id(DetailAnchor.codeSign)
                entitlementsSection.id(DetailAnchor.entitlements)
                subBundlesSection.id(DetailAnchor.subBundles)
                launchItemsSection.id(DetailAnchor.launchItems)
                sparkleSection
                appleScriptSiriSection
                iCloudSection
                notificationsSection
                behaviorsSection
                localizationSection
                iosPortSection
                buildMetadataSection
                bonjourSection
                sizeBreakdownSection.id(DetailAnchor.sizeBreakdown)
                fileSection
                plistHealthSection
                rawPlistSection.id(DetailAnchor.rawPlist)
                rawCodesignSection
            }
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        }
        .environment(\.compactReportRows, twoColumnReport)
    }

    // MARK: 搜索
    private struct SearchEntry {
        let group: String
        let key: String
        let value: String
        var section: DetailAnchor? = nil
        var file: String? = nil
    }

    private var searchQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField(L10n.t(.searchPlaceholder), text: $searchText)
                .textFieldStyle(.plain)
                .focused($searchFocused)
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(L10n.t(.clear))
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.3)))
    }

    private var searchResults: (entries: [SearchEntry], total: Int) {
        let query = searchQuery
        var out: [SearchEntry] = []
        var total = 0
        func add(_ group: String, _ key: String, _ value: String,
                 section: DetailAnchor? = nil, file: String? = nil) {
            guard key.localizedCaseInsensitiveContains(query) || value.localizedCaseInsensitiveContains(query) else { return }
            total += 1
            if out.count < 300 { out.append(.init(group: group, key: key, value: value, section: section, file: file)) }
        }
        let plistTitle = L10n.t(.rawPlist)
        for row in info.flatRows {
            add(plistTitle, row.0, row.1, section: .rawPlist)
        }
        if let ent = info.codeSign.entitlements {
            for row in InfoPlistParser.flatten(ent) {
                add(L10n.t(.entitlements), row.0, row.1, section: .entitlements)
            }
        }
        for sub in info.subBundles {
            add(L10n.t(.subBundles), sub.relativePath, sub.bundleIdentifier ?? "", section: .subBundles)
        }
        for manifest in info.privacyManifests {
            add(L10n.t(.privacyManifests), manifest.path,
                 manifest.accessedAPIs.map(\.type).joined(separator: ", "), section: .privacyManifests)
        }
        if let deps = info.dependencies {
            for entry in deps.entries {
                add(L10n.t(.dependencies), entry.path, entry.resolvedPath ?? "", section: .dependencies)
            }
        }
        for item in info.launchAgents {
            add(L10n.t(.launchAgents), item.label, item.relativePath, section: .launchItems)
        }
        for item in info.iconInspection.declaredIcons {
            add(L10n.t(.iconTitle), item.key, item.value,
                section: .icon, file: item.resolvedRelativePath)
        }
        let fileTitle = L10n.t(.bundleTree)
        let roleTitles = Dictionary(uniqueKeysWithValues: BundleRole.allCases.map { ($0, $0.title) })
        add(fileTitle, info.bundleURL.lastPathComponent, roleTitles[.bundleRoot] ?? "", file: "")
        for entry in info.bundleTree.entries {
            add(fileTitle, entry.path, entry.role.flatMap { roleTitles[$0] } ?? "", file: entry.path)
        }
        return (out, total)
    }

    private var searchResultsSection: some View {
        let (results, total) = searchResults
        return SectionView(L10n.t(.searchResults), subtitle: "\(total)") {
            if !info.bundleTree.scanComplete {
                Text(L10n.t(.bundleScanIncomplete)).font(.caption).foregroundStyle(.orange)
            }
            if total > results.count {
                Text(L10n.t(.searchLimit)).font(.caption).foregroundStyle(.secondary)
            }
            if results.isEmpty {
                PlaceholderRow(text: L10n.t(.noSearchResults))
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(results.enumerated()), id: \.offset) { _, entry in
                            VStack(alignment: .leading, spacing: 1) {
                                HStack {
                                    Text(entry.group).font(.caption2).foregroundStyle(.secondary)
                                    Spacer()
                                    if let section = entry.section {
                                        Button(L10n.t(.jumpToSection)) {
                                            searchText = ""
                                            searchFocused = false
                                            searchDestination = section
                                        }.buttonStyle(.link).font(.caption)
                                    }
                                    if let file = entry.file {
                                        Button(L10n.t(.revealInFinder)) {
                                            let url = file.isEmpty ? info.bundleURL : info.bundleURL.appendingPathComponent(file)
                                            NSWorkspace.shared.activateFileViewerSelecting([url])
                                        }.buttonStyle(.link).font(.caption)
                                    }
                                }
                                RowView(key: entry.key, value: entry.value)
                            }
                        }
                    }
                }
                .frame(maxHeight: 520)
            }
        }
    }

    // MARK: 顶部头
    private func headerSection(proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // 第一行：图标 + 名称 + 版本徽章；右上 架构 + 形态徽章两组
            HStack(alignment: .top, spacing: 16) {
                Button {
                    withAnimation { proxy.scrollTo(DetailAnchor.icon, anchor: .top) }
                } label: {
                    Group {
                        if let icon = info.icon {
                            Image(nsImage: icon)
                                .resizable()
                        } else {
                            Image(systemName: "app")
                                .resizable()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 72, height: 72)
                }
                .buttonStyle(.plain)
                .help(L10n.t(.iconTitle))
                .accessibilityLabel(L10n.t(.iconTitle))
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(info.displayName ?? info.bundleName ?? info.bundleURL.lastPathComponent)
                            .font(.system(.title2, design: .default).bold())
                        // 版本徽章 —— 一眼可见
                        if info.bundleShortVersion != nil || info.bundleVersion != nil {
                            Text(versionBadgeText())
                                .font(.system(.callout, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Capsule().strokeBorder(.tertiary.opacity(0.5)))
                        }
                    }
                    if let bid = info.bundleIdentifier {
                        Text(bid).font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                    }
                    Text(info.bundleURL.path)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                Spacer(minLength: 12)
                // 右上：架构徽章 + 形态徽章 纵向两组（均右对齐，不独占行）
                VStack(alignment: .trailing, spacing: 6) {
                    HStack(spacing: 6) { archBadges(proxy: proxy) }
                    HStack(spacing: 6) {
                        if info.lsUIElement == true {
                            Badge(text: L10n.t(.badgeAgentApp), color: .purple)
                        }
                        if info.lsBackgroundOnly == true {
                            Badge(text: L10n.t(.badgeBackground), color: .indigo)
                        }
                        if info.isIOSPort {
                            Badge(text: L10n.t(.badgeIOSPort), color: .pink)
                        }
                    }
                }
            }
            // 第二行：签名 / 有效性 / 公证（点击跳到代码签名分区）
            HStack(spacing: 6) {
                Button {
                    withAnimation { proxy.scrollTo(DetailAnchor.codeSign, anchor: .top) }
                } label: {
                    Badge(text: info.codeSign.state.localizedName,
                          color: badgeColor(for: info.codeSign.state))
                }
                .buttonStyle(.plain)
                .help(L10n.t(.goCodeSignSection))

                Button {
                    withAnimation { proxy.scrollTo(DetailAnchor.codeSign, anchor: .top) }
                } label: {
                    Badge(text: info.codeSign.validity.localizedName,
                          color: validityColor(info.codeSign.validity))
                }
                .buttonStyle(.plain)
                .help(L10n.t(.goCodeSignSection))

                if info.codeSign.strictValidity == .invalid {
                    Button {
                        withAnimation { proxy.scrollTo(DetailAnchor.codeSign, anchor: .top) }
                    } label: {
                        Badge(text: L10n.t(.badgeStrictFail), color: .orange)
                    }
                    .buttonStyle(.plain)
                    .help(L10n.t(.goCodeSignSection))
                }

                Button {
                    withAnimation { proxy.scrollTo(DetailAnchor.codeSign, anchor: .top) }
                } label: {
                    Badge(text: info.codeSign.distribution == .unknown
                          ? info.codeSign.notarization.localizedName : info.codeSign.distribution.localizedName,
                          color: distributionColor(info.codeSign.distribution))
                }
                .buttonStyle(.plain)
                .help(L10n.t(.goCodeSignSection))

                Spacer(minLength: 0)
            }
            // 第三行：沙盒 + 隔离
            HStack(spacing: 6) {
                Button {
                    withAnimation { proxy.scrollTo(DetailAnchor.entitlements, anchor: .top) }
                } label: {
                    Badge(text: info.isSandboxed.map { L10n.t($0 ? .badgeSandboxed : .badgeNoSandbox) }
                          ?? L10n.t(.sandboxUnknown),
                          color: info.isSandboxed.map { $0 ? .green : .orange } ?? .gray)
                }
                .buttonStyle(.plain)
                .help(L10n.t(.goEntitlementsSection))

                Button {
                    withAnimation { proxy.scrollTo(DetailAnchor.quarantine, anchor: .top) }
                } label: {
                    Badge(text: info.quarantine != nil ? L10n.t(.badgeIsolated) : L10n.t(.badgeNoQuarantine),
                          color: info.quarantine != nil ? .yellow : .gray)
                }
                .buttonStyle(.plain)
                .help(L10n.t(.goQuarantineSection))

                Spacer(minLength: 0)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(.quaternary.opacity(0.3)))
    }

    // MARK: 图标
    private var iconSection: some View {
        IconSectionView(icon: info.icon, inspection: info.iconInspection)
    }

    // MARK: 基本信息
    private var basicSection: some View {
        SectionView(L10n.t(.basicInfo)) {
            RowView(key: "CFBundleDisplayName", value: info.displayName ?? "—")
            RowView(key: "CFBundleName", value: info.bundleName ?? "—")
            RowView(key: "CFBundleIdentifier", value: info.bundleIdentifier ?? "—")
            RowView(key: "CFBundleShortVersionString", value: info.bundleShortVersion ?? "—")
            RowView(key: "CFBundleVersion", value: info.bundleVersion ?? "—")
            if let v = info.longVersionString { RowView(key: "CFBundleLongVersionString", value: v) }
            if let v = info.getInfoString { RowView(key: "CFBundleGetInfoString", value: v) }
            if let v = info.bundleSignature, !v.isEmpty, v != "????" {
                RowView(key: "CFBundleSignature", value: v)
            }
            RowView(key: "CFBundleExecutable", value: info.executableName ?? "—")
            RowView(key: L10n.t(.execPath), value: info.executablePath ?? "—")
            RowView(key: "CFBundlePackageType", value: info.bundlePackageType ?? "—")
            RowView(key: "CFBundleInfoDictionaryVersion", value: info.infoDictionaryVersion ?? "—")
            RowView(key: "CFBundleDevelopmentRegion", value: info.developmentRegion ?? "—")
            if let v = info.principalClass { RowView(key: "NSPrincipalClass", value: v) }
            ForEach(["CFBundleIconName", "CFBundleIconFile", "NSMainNibFile", "NSMainStoryboardFile"], id: \.self) { key in
                if let value = info.rawInfoPlist[key] { RowView(key: key, value: InfoPlistParser.describe(value)) }
            }
            if let v = info.humanReadableCopyright { RowView(key: "NSHumanReadableCopyright", value: v) }
            if !info.supportedPlatforms.isEmpty {
                RowView(key: "CFBundleSupportedPlatforms", value: info.supportedPlatforms.joined(separator: ", "))
            }
        }
    }

    // MARK: 运行时 / 部署
    private var runtimeSection: some View {
        SectionView(L10n.t(.runtime)) {
            if let v = info.lsMinimumSystemVersion {
                RowView(key: "LSMinimumSystemVersion", value: v)
            }
            if let v = info.minimumOSVersionIOS {
                RowView(key: "MinimumOSVersion", value: v)
            }
            // Info.plist 两个键都缺失时, 用 Mach-O 切片声明的最低系统版本兜底
            if info.lsMinimumSystemVersion == nil, info.minimumOSVersionIOS == nil,
               let v = info.machOMinimumOSVersion {
                RowView(key: L10n.t(.machOMinOS), value: v)
            }
            if info.lsMinimumSystemVersion == nil, info.minimumOSVersionIOS == nil,
               info.machOMinimumOSVersion == nil {
                RowView(key: "LSMinimumSystemVersion", value: "—")
            }
            if !info.lsMinimumSystemVersionByArchitecture.isEmpty {
                Divider().padding(.vertical, 2)
                Text(L10n.t(.lsMinByArch))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(info.lsMinimumSystemVersionByArchitecture.keys.sorted(), id: \.self) { arch in
                    RowView(key: arch,
                            value: info.lsMinimumSystemVersionByArchitecture[arch] ?? "—")
                }
            }
            if let v = info.applicationCategoryType {
                RowView(key: "LSApplicationCategoryType", value: v)
            }
            if let priority = info.rawInfoPlist["LSArchitecturePriority"] {
                RowView(key: "LSArchitecturePriority", value: InfoPlistParser.describe(priority))
            }
            optionalBoolRow("LSRequiresAquaSystemAppearance", info.requiresAquaSystemAppearance)
            optionalBoolRow("NSHighResolutionCapable", info.highResolutionCapable)
            optionalBoolRow("NSSupportsHighResolutionDisplays", info.supportsHighResolutionDisplays)
            optionalBoolRow("NSCanAnimateAlpha", info.canAnimateAlpha)
            optionalBoolRow("NSSupportsAutomaticGraphicsSwitching", info.supportsAutomaticGraphicsSwitching)
            optionalBoolRow("NSQuitAlwaysKeepsWindows", info.quitAlwaysKeepsWindows)
            optionalBoolRow("NSPrefersDisplaySafeAreaCompatibilityMode", info.prefersDisplaySafeAreaCompatibilityMode)
            optionalBoolRow("LSBackgroundOnly", info.lsBackgroundOnly)
            optionalBoolRow("CSResourcesFileMapped", info.csResourcesFileMapped)
            optionalBoolRow("CFBundleUses24HourClock", info.uses24HourClock)
            if !info.lsEnvironment.isEmpty {
                Divider().padding(.vertical, 2)
                Text("LSEnvironment")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(info.lsEnvironment.keys.sorted(), id: \.self) { k in
                    RowView(key: k, value: info.lsEnvironment[k] ?? "—")
                }
            }
            let toolchain: [(String, String?)] = [
                ("DTSDKName", info.sdkVersion),
                ("DTPlatformName", info.platformName),
                ("DTPlatformVersion", info.platformVersion),
                ("DTSDKBuild", info.sdkBuild),
                ("DTPlatformBuild", info.platformBuild),
                ("DTXcode", info.xcodeVersion),
                ("DTXcodeBuild", info.xcodeBuild),
                ("DTCompiler", info.dtCompiler),
                ("BuildMachineOSBuild", info.buildMachineOSBuild)
            ]
            let present = toolchain.filter { $0.1 != nil }
            if !present.isEmpty {
                Divider().padding(.vertical, 2)
                Text(L10n.t(.buildToolchain))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(Array(present.enumerated()), id: \.offset) { _, item in
                    RowView(key: item.0, value: item.1 ?? "—")
                }
            }
        }
    }

    // MARK: 架构
    private var architecturesSection: some View {
        SectionView(L10n.t(.architectures),
                    subtitle: "Universal slices") {
            if info.architectures.isEmpty {
                PlaceholderRow(text: L10n.t(.noExecOrIntelSlice))
            } else {
                ForEach(Array(info.architectures.enumerated()), id: \.offset) { _, arch in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(arch.name).font(.system(.body, design: .monospaced).bold())
                            Text("· \(arch.cpuType) · \(arch.bits)-bit")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        RowView(key: L10n.t(.sliceSize), value: formattedSize(arch.fileSize))
                        RowView(key: L10n.t(.offsetInFat), value: arch.offsetInFat == 0 ? L10n.t(.nonFat) : "0x\(String(arch.offsetInFat, radix: 16))")
                        RowView(key: L10n.t(.cpuSubtype), value: "0x\(String(UInt32(bitPattern: arch.cpuSubtype), radix: 16))")
                        if let uuid = arch.uuid { RowView(key: "LC_UUID", value: uuid.uuidString) }
                        if let hash = info.codeSign.sliceCDHashes[arch.offsetInFat] { RowView(key: "CDHash", value: hash) }
                        ForEach(Array(arch.builds.enumerated()), id: \.offset) { _, build in
                            RowView(key: build.platform, value: "minos: \(build.minOS ?? "—") · SDK: \(build.sdk ?? "—")")
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    // MARK: 依赖库
    private func dependencySection(_ dep: DependencyInfo?) -> some View {
        SectionView(L10n.t(.dependencies), subtitle: dep.map { "\($0.total)" } ?? "—") {
            if let dep {
                RowView(key: L10n.t(.depTotal), value: "\(dep.total)")
                RowView(key: L10n.t(.depSystem), value: "\(dep.systemCount)")
                RowView(key: L10n.t(.depMissing), value: "\(dep.missing.count)",
                        warning: dep.missing.isEmpty ? nil : L10n.t(.warnDepsMissing))
                RowView(key: L10n.t(.depWeak), value: "\(dep.weak.count)")
                RowView(key: L10n.t(.depArchMismatch), value: "\(dep.archMismatches.count)",
                        warning: dep.archMismatches.isEmpty ? nil : L10n.t(.warnDepsArch))
                RowView(key: L10n.t(.depRPaths), value: "\(dep.rpaths.count)")

                if !dep.rpaths.isEmpty {
                    DisclosureGroup(L10n.t(.depRPaths)) {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(Array(dep.runPaths.enumerated()), id: \.offset) { _, group in
                                if !group.paths.isEmpty {
                                    RowView(key: group.architecture, value: group.paths.joined(separator: "\n"))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                if !dep.entries.isEmpty {
                    Divider().padding(.vertical, 2)
                    DisclosureGroup("\(L10n.t(.showAllDeps)) (\(dep.total))") {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 6) {
                                ForEach(sortedDependencies(dep)) { entry in
                                    dependencyRow(entry)
                                }
                            }
                        }
                        .frame(maxHeight: 320)
                    }
                }
            } else {
                PlaceholderRow(text: L10n.t(.noDependencies))
            }
        }
    }

    private var dependenciesSection: some View { dependencySection(info.dependencies) }

    private func sortedDependencies(_ dep: DependencyInfo) -> [DependencyInfo.Entry] {
        dep.entries.sorted {
            let a = dependencyRank($0), b = dependencyRank($1)
            return a == b ? $0.path < $1.path : a < b
        }
    }

    private func dependencyRank(_ entry: DependencyInfo.Entry) -> Int {
        switch entry.status {
        case .missing:      return 0
        case .archMismatch: return 1
        case .unverified:   return 2
        case .ok:           return 2
        case .system:       return 3
        }
    }

    private func dependencyColor(_ entry: DependencyInfo.Entry) -> Color {
        switch entry.status {
        case .missing:      return .red
        case .archMismatch: return .orange
        case .unverified:   return .gray
        case .ok:           return .green
        case .system:       return .gray
        }
    }

    private func dependencyIcon(_ entry: DependencyInfo.Entry) -> String {
        switch entry.status {
        case .missing:      return "xmark.octagon.fill"
        case .archMismatch: return "exclamationmark.triangle.fill"
        case .unverified:   return "questionmark.circle"
        case .ok:           return "checkmark.circle"
        case .system:       return "shippingbox"
        }
    }

    private func dependencyRow(_ entry: DependencyInfo.Entry) -> some View {
        DisclosureGroup {
            ForEach(Array(entry.references.enumerated()), id: \.offset) { _, reference in
                RowView(key: reference.architecture, value: "\(reference.kind.rawValue) · \(L10n.t(reference.status.label))")
                if let version = reference.currentVersion { RowView(key: L10n.t(.dylibCurrentVersion), value: version) }
                if let version = reference.compatibilityVersion { RowView(key: L10n.t(.dylibCompatibilityVersion), value: version) }
                if let path = reference.resolvedPath { RowView(key: L10n.t(.resolvedPath), value: path) }
                if let path = reference.matchedRPath { RowView(key: "LC_RPATH", value: path) }
            }
        } label: {
            HStack(spacing: 8) {
            Image(systemName: dependencyIcon(entry))
                .font(.caption)
                .foregroundStyle(dependencyColor(entry))
                .frame(width: 16)
            Text(entry.path)
                .font(.system(.caption2, design: .monospaced))
                .lineLimit(1)
                .truncationMode(.middle)
                .textSelection(.enabled)
                .help(entry.resolvedPath ?? entry.path)
            Spacer()
                Badge(text: L10n.t(entry.status.label), color: dependencyColor(entry))
            }
        }
    }

    private func componentInspector(_ component: SubBundle) -> some View {
        let parent = info.bundleURL
        let bookmark = appState.currentAppBookmark
        return ComponentInspector(parent: parent, bookmark: bookmark, component: component) { details in
            SectionView(L10n.t(.componentDetails)) {
                RowView(key: L10n.t(.signState), value: details.signatureState.localizedName)
                if let path = details.executablePath { RowView(key: "CFBundleExecutable", value: path) }
                ForEach(details.minimumOS, id: \.0) { row in RowView(key: row.0, value: row.1) }
                ForEach(Array(details.architectures.enumerated()), id: \.offset) { _, arch in
                    RowView(key: arch.name, value: arch.builds.map { "\($0.platform) · minos: \($0.minOS ?? "—")" }.joined(separator: "\n"))
                }
            }
            Text(L10n.t(.componentDependencyScope)).font(.caption).foregroundStyle(.secondary)
            dependencySection(details.dependencies)
            SectionView(L10n.t(.entitlements), subtitle: "\(details.entitlements.count)") {
                if details.entitlements.isEmpty { PlaceholderRow(text: "—") }
                ForEach(details.entitlements, id: \.0) { row in RowView(key: row.0, value: row.1) }
            }
        }
    }

    // MARK: 文档类型    /// 数量超过该阈值时启用固定高度内嵌滚动，避免单一分区把整页拉得太长。
    private static let documentTypesCollapsableThreshold = 6

    private var documentTypesSection: some View {
        SectionView(L10n.t(.documentTypes), subtitle: "\(info.documentTypes.count)") {
            if info.documentTypes.isEmpty {
                PlaceholderRow(text: L10n.t(.noneDocType))
            } else {
                // 数量较多：固定高度 + 提示 + 内嵌滚动
                let bodyContent = VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(info.documentTypes.enumerated()), id: \.offset) { _, doc in
                        DocumentTypeRowView(doc: doc)
                    }
                }

                if info.documentTypes.count > Self.documentTypesCollapsableThreshold {
                    ScrollView {
                        bodyContent
                    }
                    .frame(maxHeight: 280)
                    .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.2)))
                } else {
                    bodyContent
                }
            }
            if !info.exportedTypeIdentifiers.isEmpty || !info.importedTypeIdentifiers.isEmpty {
                Divider().padding(.vertical, 4)
                RowView(key: "Exported UTIs", value: "\(info.exportedTypeIdentifiers.count)")
                RowView(key: "Imported UTIs", value: "\(info.importedTypeIdentifiers.count)")
            }
            if !info.services.isEmpty {
                RowView(key: "NSServices", value: "\(info.services.count) \(L10n.t(.entryUnit))")
            }
        }
    }

    // MARK: URL Schemes
    private var urlSchemesSection: some View {
        SectionView(L10n.t(.urlSchemes), subtitle: "\(info.urlSchemes.count)") {
            if info.urlTypes.isEmpty {
                PlaceholderRow(text: L10n.t(.noUrlScheme))
            } else {
                ForEach(Array(info.urlTypes.enumerated()), id: \.offset) { _, type in
                    if let name = type.name { RowView(key: "CFBundleURLName", value: name) }
                    if let role = type.role { RowView(key: "CFBundleTypeRole", value: role) }
                    RowView(key: "CFBundleURLSchemes", value: type.schemes.map { "\($0)://" }.joined(separator: ", "))
                }
            }
        }
    }

    // MARK: 隐私 / TCC 权限描述
    private var privacySection: some View {
        SectionView(
            L10n.t(.privacy),
            subtitle: "\(info.privacyEntries.count)"
        ) {
            if info.privacyEntries.isEmpty {
                PlaceholderRow(text: L10n.t(.noUsageDescription))
            } else {
                ForEach(info.privacyEntries) { e in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Image(systemName: e.systemImage)
                                .font(.title3)
                                .foregroundStyle(.tint)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(e.displayTitle).font(.body.bold())
                                Text(e.key)
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        if !e.description.isEmpty {
                            Text(e.description)
                                .font(.system(.callout, design: .default))
                                .foregroundStyle(.primary)
                                .padding(.leading, 32)
                                .textSelection(.enabled)
                        }
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.3)))
                }
            }
        }
    }

    // MARK: 隐私清单
    private var privacyManifestsSection: some View {
        SectionView(L10n.t(.privacyManifests),
                    subtitle: "\(info.privacyManifests.count)") {
            if info.privacyManifests.isEmpty {
                PlaceholderRow(text: L10n.t(.noPrivacyManifest))
            } else {
                ForEach(info.privacyManifests) { manifest in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            Text(manifest.path)
                                .font(.system(.caption, design: .monospaced).bold())
                            if let tracking = manifest.tracking {
                                Badge(text: "\(L10n.t(.privacyTracking)): \(tracking ? "YES" : "NO")",
                                      color: tracking ? .red : .gray)
                            }
                            Spacer()
                        }
                        if !manifest.accessedAPIs.isEmpty {
                            Text(L10n.t(.privacyAccessedAPIs))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            ForEach(Array(manifest.accessedAPIs.enumerated()), id: \.offset) { _, api in
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(api.type)
                                        .font(.system(.caption2, design: .monospaced))
                                    if !api.reasons.isEmpty {
                                        Text("\(L10n.t(.privacyReasons)): \(api.reasons.joined(separator: ", "))")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.leading, 12)
                            }
                        }
                        if !manifest.collectedData.isEmpty {
                            Text(L10n.t(.privacyCollectedData)).font(.caption).foregroundStyle(.secondary)
                            ForEach(Array(manifest.collectedDataDetails.enumerated()), id: \.offset) { _, entry in
                                RowView(key: entry.type, value: entry.detail)
                            }
                        }
                        if !manifest.trackingDomains.isEmpty {
                            RowView(key: L10n.t(.privacyTrackingDomains),
                                    value: manifest.trackingDomains.joined(separator: ", "))
                        }
                        if manifest.isEmpty {
                            Text("—")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.3)))
                }
            }
        }
    }

    // MARK: 网络安全 ATS · Electron
    private var atsSection: some View {
        let ats = info.appTransportSecurity
        let asar = info.electronAsarIntegrity
        return SectionView(
            L10n.t(.ats),
            subtitle: (ats == nil && asar == nil) ? L10n.t(.atsNone) :
                [ats != nil ? "ATS" : nil, asar != nil ? "Asar" : nil]
                    .compactMap { $0 }.joined(separator: ", ")
        ) {
            if let ats = ats {
                Text("NSAppTransportSecurity")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(InfoPlistParser.flatten(ats).sorted { $0.0 < $1.0 }, id: \.0) { row in
                    RowView(key: row.0, value: row.1)
                }
            }
            if let asar = asar {
                if ats != nil { Divider().padding(.vertical, 4) }
                Text("ElectronAsarIntegrity")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(InfoPlistParser.flatten(asar).sorted { $0.0 < $1.0 }, id: \.0) { row in
                    RowView(key: row.0, value: row.1)
                }
            }
            if ats == nil && asar == nil {
                PlaceholderRow(text: L10n.t(.noATS))
            }
        }
    }

    // MARK: 扩展属性全列表
    private var xattrsSection: some View {
        SectionView(
            L10n.t(.xattrs),
            subtitle: "\(info.extendedXattrs.names.count)"
        ) {
            if info.extendedXattrs.names.isEmpty {
                PlaceholderRow(text: L10n.t(.noneXattrs))
            } else {
                ForEach(info.extendedXattrs.names, id: \.self) { name in
                    RowView(
                        key: name,
                        value: info.extendedXattrs.descriptions[name] ?? L10n.t(.emptyDesc)
                    )
                }
            }
        }
    }

    // MARK: Quarantine
    private var quarantineSection: some View {
        let q = info.quarantine
        return SectionView(
            L10n.t(.quarantine),
            subtitle: q == nil ? "—" : L10n.t(.badgeIsolated)
        ) {
            if let q = q {
                RowView(key: L10n.t(.rawValue), value: q.raw)
                RowView(key: "Flags", value: q.flags)
                RowView(key: L10n.t(.downloadAgent), value: q.agent.isEmpty ? "—" : q.agent)
                if !q.uuid.isEmpty {
                    RowView(key: L10n.t(.downloadUUID), value: q.uuid)
                }
                RowView(key: L10n.t(.timestampHex), value: q.timestampString)
                if let d = q.downloadDate {
                    RowView(key: L10n.t(.downloadTime), value: iso(d))
                }

                Divider().padding(.vertical, 4)

                HStack {
                    Button {
                        copyToPasteboard("xattr -d com.apple.quarantine \(shellQuotedPath)")
                    } label: {
                        Label(L10n.t(.copyRemoveCmd), systemImage: "doc.on.doc")
                    }
                    .buttonStyle(.borderedProminent)

                    Spacer()

                    Text(L10n.t(.pasteToRemoveHint))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 360, alignment: .trailing)
                }
            } else {
                PlaceholderRow(text: L10n.t(.noQuarantineHint))
            }
        }
    }

    // MARK: 代码签名
    private var codeSignSection: some View {
        let cs = info.codeSign
        return SectionView(L10n.t(.codeSigning)) {
            RowView(key: L10n.t(.signState), value: cs.state.localizedName)
            RowView(key: L10n.t(.validity), value: cs.validity.localizedName)
            RowView(key: L10n.t(.strictValidation), value: cs.strictValidity.strictName)
            RowView(key: L10n.t(.distribution), value: cs.distribution.localizedName)
            RowView(key: L10n.t(.notarization), value: cs.notarization.localizedName)
            RowView(key: L10n.t(.stapledTicket), value: cs.hasStapledTicket.map(bool) ?? L10n.t(.nUnknown))
            ForEach([(L10n.Key.validity, cs.basicStatus), (.strictValidation, cs.strictStatus), (.signState, cs.inspectionStatus)], id: \.0) { label, status in
                if let status, status != 0 {
                    RowView(key: L10n.t(label), value: CodeSignReader.statusDescription(status))
                }
            }
            if !cs.strictIssues.isEmpty {
                DisclosureGroup(L10n.t(.signatureFailureDetails)) {
                    ForEach(cs.strictIssues, id: \.self) { issue in
                        HStack {
                            RowView(key: L10n.t(issue.kind.title), value: issue.value)
                            if let path = issue.path, issue.kind != .missing {
                                Button {
                                    NSWorkspace.shared.activateFileViewerSelecting([info.bundleURL.appendingPathComponent(path)])
                                } label: {
                                    Image(systemName: "folder")
                                }
                                .help(L10n.t(.revealInFinder))
                                .accessibilityLabel(L10n.t(.revealInFinder))
                            }
                        }
                    }
                }
            }

            Divider().padding(.vertical, 2)
            Text(L10n.t(.consistencyCheck))
                .font(.caption)
                .foregroundStyle(.secondary)
            if let ok = info.bundleIDMatchesSignature {
                RowView(key: L10n.t(.consistencyBundleID),
                        value: ok ? L10n.t(.match) : L10n.t(.mismatch),
                        warning: ok ? nil : L10n.t(.warnBundleIDMismatch))
            }
            if let ok = info.plistTeamMatchesSignature {
                RowView(key: L10n.t(.consistencyTeamID),
                        value: ok ? L10n.t(.match) : L10n.t(.mismatch),
                        warning: ok ? nil : L10n.t(.warnTeamIDPlistMismatch))
            }
            RowView(key: L10n.t(.hardenedRuntime),
                    value: cs.hasHardenedRuntime ? "YES" : "NO",
                    warning: cs.hasHardenedRuntime ? nil : L10n.t(.warnNoHardenedRuntime))
            RowView(key: L10n.t(.libraryValidation),
                     value: cs.hasLibraryValidation.map(bool) ?? L10n.t(.nUnknown),
                     warning: cs.hasLibraryValidation == false ? L10n.t(.warnNoLibraryValidation) : nil)

            // 手动验证命令 — 沙盒内无法调用 spctl/codesign, 提供复制命令让用户在终端运行
            HStack(spacing: 10) {
                Button {
                    copyToPasteboard("codesign --verify --verbose=3 --strict --deep \(shellQuotedPath)")
                } label: {
                    Label(L10n.t(.copyCodesignCmd), systemImage: "doc.on.doc")
                }
                .buttonStyle(.bordered)

                Button {
                    copyToPasteboard("spctl --assess -vvv \(shellQuotedPath)")
                } label: {
                    Label(L10n.t(.copySpctlCmd), systemImage: "doc.on.doc")
                }
                .buttonStyle(.bordered)

                Spacer()

                Text(L10n.t(.pasteToVerifyHint))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 320, alignment: .trailing)
            }
            .padding(.vertical, 2)

            if let v = cs.format { RowView(key: "Format", value: v) }
            if let v = cs.identifier { RowView(key: "Identifier", value: v) }
            RowView(key: "TeamIdentifier", value: cs.teamIdentifier ?? "not set")
            if let v = cs.signatureType { RowView(key: "Signature", value: v) }
            if let v = cs.signatureSize { RowView(key: "Signature size", value: v) }
            if let v = cs.runtimeVersion { RowView(key: "Runtime Version", value: v) }
            if let v = cs.platformIdentifier { RowView(key: "Platform identifier", value: v) }
            if let v = cs.source { RowView(key: "Source", value: v) }

            if let v = cs.flags { RowView(key: L10n.t(.flagsRaw), value: v) }
            if !cs.decodedFlags.isEmpty {
                RowView(key: L10n.t(.flagsDecoded), value: cs.decodedFlags.joined(separator: ", "))
            }

            if let v = cs.cdHash { RowView(key: "CDHash", value: v) }
            if let v = cs.candidateCDHashFull { RowView(key: "CandidateCDHashFull", value: v) }
            if let v = cs.hashType { RowView(key: "Hash type", value: v) }
            if let v = cs.hashChoices { RowView(key: "Hash choices", value: v) }
            if let v = cs.signingTime { RowView(key: "Signing Time", value: v) }
            if let v = cs.secureTimestamp { RowView(key: L10n.t(.secureTimestamp), value: iso(v)) }
            if let v = cs.designatedRequirement { RowView(key: L10n.t(.designatedRequirement), value: v) }
            if let v = cs.totalSignatures { RowView(key: "Total signatures", value: v) }
            if let v = cs.chosenSignature { RowView(key: "Chosen signature", value: v) }
            if let v = cs.infoPlistEntries { RowView(key: "Info.plist entries", value: v) }

            if !cs.authorities.isEmpty {
                Divider().padding(.vertical, 4)
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t(.authorityChain))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ForEach(cs.authorities, id: \.self) { a in
                        RowView(key: "• ", value: a)
                    }
                }
            }

            if !cs.certificates.isEmpty {
                Divider().padding(.vertical, 4)
                DisclosureGroup(L10n.t(.certDetails)) {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(cs.certificates) { cert in
                            certificateRow(cert)
                        }
                    }
                    .padding(.top, 4)
                }
            }
        }
    }

    @ViewBuilder
    private func certificateRow(_ cert: CodeSignInfo.CertificateInfo) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(cert.summary)
                    .font(.system(.caption, design: .monospaced).bold())
                if cert.isExpired {
                    Badge(text: L10n.t(.certExpired), color: .red)
                } else if cert.isExpiringSoon {
                    Badge(text: L10n.t(.certExpiringSoon), color: .orange)
                }
                Spacer()
            }
            if let issuer = cert.issuer {
                certLine(L10n.t(.certIssuer), issuer)
            }
            if let nb = cert.notBefore, let na = cert.notAfter {
                certLine(L10n.t(.certValidity),
                         "\(Self.certDateFormatter.string(from: nb)) → \(Self.certDateFormatter.string(from: na))")
            }
            if let fp = cert.sha256 {
                certLine(L10n.t(.certFingerprint), fp)
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.3)))
    }

    private func certLine(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.caption2, design: .monospaced))
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Entitlements
    /// 数量超过该阈值时启用固定高度内嵌滚动，避免单一分区把整页拉得太长。
    private static let entitlementsCollapsableThreshold = 12

    private var entitlementsSection: some View {
        let cs = info.codeSign
        return SectionView(L10n.t(.entitlements),
                           subtitle: cs.entitlements == nil ? "—" : "\(cs.entitlements!.count)") {
            // 顶部明确显示沙盒状态
            RowView(key: "App Sandbox",
                     value: info.sandboxDescription)
            if let raw = cs.entitlementsRaw, !raw.isEmpty {
                HStack {
                    Button {
                        copyToPasteboard(raw)
                    } label: {
                        Label(L10n.t(.copyEntitlementsXML), systemImage: "doc.on.doc")
                    }
                    .buttonStyle(.bordered)
                    Spacer()
                }
            }
            if let ent = cs.entitlements, !ent.isEmpty {
                let risky = EntitlementAudit.riskyKeys(in: ent)
                if !risky.isEmpty {
                    Label("\(L10n.t(.riskCount)): \(risky.count)", systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
                let rows = InfoPlistParser.flatten(ent).sorted { $0.0 < $1.0 }
                let bodyContent = VStack(alignment: .leading, spacing: 8) {
                    ForEach(rows, id: \.0) { row in
                        RowView(key: row.0, value: row.1,
                                warning: EntitlementAudit.warning(for: row.0))
                    }
                }

                if rows.count > Self.entitlementsCollapsableThreshold {
                    ScrollView {
                        bodyContent
                    }
                    .frame(maxHeight: 320)
                    .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.2)))
                } else {
                    bodyContent
                }
            } else if let raw = cs.entitlementsRaw {
                DisclosureGroup(L10n.t(.discloseRawXml)) {
                    ScrollView(.horizontal) {
                        Text(raw)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 220)
                }
            } else {
                PlaceholderRow(text: L10n.t(.noEntitlements))
            }
        }
    }

    // MARK: 体积构成
    private var sizeBreakdownSection: some View {
        SectionView(L10n.t(.sizeBreakdown), subtitle: info.formattedFileSize()) {
            if !info.bundleTree.scanComplete {
                Text(L10n.t(.bundleScanIncomplete)).font(.caption).foregroundStyle(.orange)
            }
            if info.sizeBreakdown.isEmpty {
                PlaceholderRow(text: "—")
            } else {
                ForEach(info.sizeBreakdown) { item in
                    let pct = info.fileSize == 0
                        ? 0
                        : Double(item.size) / Double(info.fileSize) * 100
                    RowView(key: item.name,
                            value: "\(formattedSize(item.size)) (\(String(format: "%.1f", pct))%)")
                }
            }
            if !info.bundleTree.largestFiles.isEmpty {
                DisclosureGroup(L10n.t(.largestFiles)) {
                    ForEach(info.bundleTree.largestFiles) { file in
                        if let size = file.size {
                            RowView(key: file.path, value: "\(formattedSize(size)) (\(size) \(L10n.t(.bytesUnit)))")
                                .contextMenu {
                                    Button(L10n.t(.revealInFinder)) {
                                        NSWorkspace.shared.activateFileViewerSelecting([info.bundleURL.appendingPathComponent(file.path)])
                                    }
                                }
                        }
                    }
                }
            }
        }
    }

    // MARK: 文件树
    private var bundleTreeSection: some View {
        BundleTreeSection(tree: info.bundleTree,
                          bundleURL: info.bundleURL,
                          appIcon: info.icon,
                          onHide: { appState.showFileTree = false })
    }

    // MARK: 文件信息
    private var fileSection: some View {
        SectionView(L10n.t(.fileInfo)) {
            RowView(key: L10n.t(.fullPath), value: info.bundleURL.path)
            if info.resolvedBundlePath != info.bundleURL.path {
                RowView(key: L10n.t(.resolvedPath), value: info.resolvedBundlePath)
            }
            RowView(key: L10n.t(.systemLocation), value: info.isSystemLocation ? "YES" : "NO")
            Text(L10n.t(.systemLocationHint))
                .font(.caption2)
                .foregroundStyle(.secondary)
            RowView(key: L10n.t(.totalSize), value: "\(info.formattedFileSize()) (\(info.fileSize) \(L10n.t(.bytesUnit)))")
            RowView(key: L10n.t(.modifiedTime), value: info.modificationDate.map { iso($0) } ?? "—")
            RowView(key: L10n.t(.createdTime), value: info.creationDate.map { iso($0) } ?? "—")
            RowView(key: L10n.t(.permissionsOctal), value: info.permissions ?? "—")
            RowView(key: L10n.t(.masReceipt), value: info.hasMASReceipt ? "YES" : "NO")
        }
    }

    // MARK: 子 bundle (Frameworks / Helpers / XPC / PlugIns)
    /// 数量超过该阈值时启用固定高度内嵌滚动，避免单一分区把整页拉得太长。
    private static let subBundlesCollapsableThreshold = 4

    private var subBundlesSection: some View {
        let issueCount = info.subBundles.filter { info.subBundleIssue($0) != nil }.count
        return SectionView(
            L10n.t(.subBundles),
            subtitle: "\(info.subBundles.count) · \(formattedSize(info.subBundlesTotalSize))"
                + (issueCount > 0 ? " · ⚠︎ \(issueCount)" : "")
        ) {
            if info.subBundles.isEmpty {
                PlaceholderRow(text: "—")
            } else {
                let bodyContent = VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(info.subBundles.enumerated()), id: \.element.id) { i, sub in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Image(systemName: subBundleIcon(for: sub.kind))
                                    .foregroundStyle(.tint)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(sub.relativePath)
                                        .font(.system(.body, design: .monospaced).bold())
                                    if let bid = sub.bundleIdentifier {
                                        Text(bid)
                                            .font(.system(.caption2, design: .monospaced))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Badge(text: sub.signatureState.localizedName,
                                      color: sub.validity == .invalid
                                        ? .red
                                        : badgeColor(for: sub.signatureState))
                            }
                             if let version = sub.shortVersion { RowView(key: "CFBundleShortVersionString", value: version) }
                             if let build = sub.buildVersion { RowView(key: "CFBundleVersion", value: build) }
                            if let exec = sub.executableName {
                                RowView(key: "CFBundleExecutable", value: exec)
                            }
                            if let sig = sub.signatureType {
                                RowView(key: "Signature", value: sig)
                            }
                            if sub.validity != .untested {
                                RowView(key: L10n.t(.validity), value: sub.validity.localizedName)
                            }
                            if sub.strictValidity != .untested {
                                RowView(key: L10n.t(.strictValidation), value: sub.strictValidity.strictName)
                            }
                            if let team = sub.teamIdentifier {
                                RowView(key: "TeamIdentifier", value: team)
                            }
                            if !sub.architectures.isEmpty {
                                RowView(key: L10n.t(.archShort),
                                        value: sub.architectures.joined(separator: ", "))
                            }
                            if let v = sub.extensionPoint {
                                RowView(key: "NSExtensionPointIdentifier", value: v)
                            }
                            if let v = sub.principalClass {
                                RowView(key: "NSExtensionPrincipalClass", value: v)
                            }
                            if let v = sub.xpcServiceType {
                                RowView(key: "XPCService.ServiceType", value: v)
                            }
                            if let v = sub.xpcRunLoopType {
                                RowView(key: "XPCService.RunLoopType", value: v)
                            }
                            if let runtime = sub.runtimeVersion {
                                RowView(key: "Runtime Version", value: runtime)
                            }
                            if let issue = info.subBundleIssue(sub) {
                                Label(issue, systemImage: "exclamationmark.triangle.fill")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                                    .padding(.leading, 28)
                            }
                            Button(L10n.t(.componentDetails)) { selectedComponent = sub }
                                .buttonStyle(.link).font(.caption)
                        }
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.3)))
                        if i < info.subBundles.count - 1 { Spacer().frame(height: 4) }
                    }
                }

                if info.subBundles.count > Self.subBundlesCollapsableThreshold {
                    ScrollView {
                        bodyContent
                    }
                    .frame(maxHeight: 360)
                    .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.2)))
                } else {
                    bodyContent
                }
            }
        }
    }

    // MARK: Info.plist 健康检查
    private var plistHealthSection: some View {
        let health = info.infoPlistHealth
        let issues = health.issueCount
        return SectionView(L10n.t(.plistHealth),
                           subtitle: issues == 0 ? L10n.t(.healthOK) : "\(issues) \(L10n.t(.healthIssues))") {
            RowView(key: L10n.t(.plistPath), value: health.path ?? "—")
            RowView(key: L10n.t(.plistFormat), value: health.format ?? "—")
            RowView(key: L10n.t(.missingKeys),
                    value: health.missingKeys.isEmpty ? L10n.t(.healthOK)
                        : health.missingKeys.joined(separator: ", "),
                    warning: health.missingKeys.isEmpty ? nil : L10n.t(.warnMissingPlistKeys))
            if !health.invalidKeys.isEmpty {
                RowView(key: L10n.t(.invalidPlistKeys), value: health.invalidKeys.joined(separator: ", "))
            }
            RowView(key: L10n.t(.executableExists), value: L10n.t(health.executableStatus.label),
                    warning: health.executableStatus == .missing ? L10n.t(.warnNoExecutable) : nil)
            RowView(key: L10n.t(.codeSignatureResources),
                    value: health.hasCodeSignature ? "YES" : "NO")
        }
    }

    // MARK: 原始 Info.plist
    private var rawPlistSection: some View {
        SectionView(L10n.t(.rawPlist),
                    subtitle: "\(info.flatRows.count)") {
            DisclosureGroup(L10n.t(.disclosePlistAll)) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(info.flatRows, id: \.0) { row in
                            RowView(key: row.0, value: row.1)
                        }
                    }
                }
                .frame(maxHeight: 360)
            }
        }
    }

    // MARK: 签名详情 (合成)
    private var rawCodesignSection: some View {
        SectionView(L10n.t(.rawCodesign)) {
            DisclosureGroup(L10n.t(.discloseCodesignDetail)) {
                ScrollView {
                    Text(info.codeSign.detailRaw.isEmpty ? L10n.t(.emptyPlaceholder) : info.codeSign.detailRaw)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 280)
            }
        }
    }

    // MARK: Launch Agents / Daemons
    @ViewBuilder
    private var launchItemsSection: some View {
        let privilegedHelpers = info.rawInfoPlist["SMPrivilegedExecutables"] as? [String: Any] ?? [:]
        if !info.launchAgents.isEmpty || !privilegedHelpers.isEmpty {
            SectionView(L10n.t(.launchAgents), subtitle: "\(info.launchAgents.count)") {
                ForEach(info.launchAgents) { item in
                    DisclosureGroup(item.label) {
                        RowView(key: item.kind == .agent ? "LaunchAgent" : "LaunchDaemon", value: item.relativePath)
                        if item.plist == nil {
                            PlaceholderRow(text: L10n.t(.unreadablePlaceholder))
                        }
                        ForEach(item.configurationRows, id: \.0) { row in
                            RowView(key: row.0, value: row.1)
                        }
                    }
                }
                if !privilegedHelpers.isEmpty {
                    Text("SMPrivilegedExecutables").font(.caption).foregroundStyle(.secondary)
                    ForEach(InfoPlistParser.flatten(privilegedHelpers), id: \.0) { row in
                        RowView(key: row.0, value: row.1)
                    }
                }
            }
        }
    }

    // MARK: Sparkle 自动更新
    private var sparkleSection: some View {
        if let sp = info.extra.sparkle {
            return AnyView(
                SectionView(L10n.t(.sparkle),
                            subtitle: sp.feedURL ?? "—") {
                    if let v = sp.feedURL { RowView(key: "SUFeedURL", value: v) }
                    if let v = sp.publicEDKey { RowView(key: "SUPublicEDKey", value: v) }
                    if let v = sp.publicDSAKeyFile { RowView(key: "SUPublicDSAKeyFile", value: v) }
                    if let v = sp.bundleName { RowView(key: "SUBundleName", value: v) }
                    if let v = sp.enableAutomaticChecks { RowView(key: "SUEnableAutomaticChecks", value: bool(v)) }
                    if let v = sp.scheduledCheckInterval {
                        RowView(key: "SUScheduledCheckInterval",
                                value: "\(v) \(L10n.t(.secUnit)) (\(Double(v)/86400) \(L10n.t(.dayUnit)))")
                    }
                    if let v = sp.allowsAutomaticUpdates { RowView(key: "SUAllowsAutomaticUpdates", value: bool(v)) }
                    if let v = sp.enableInstallerLauncherService { RowView(key: "SUEnableInstallerLauncherService", value: bool(v)) }
                    if let v = sp.enableDownloaderService { RowView(key: "SUEnableDownloaderService", value: bool(v)) }
                    if let v = sp.showReleaseNotes { RowView(key: "SUShowReleaseNotes", value: bool(v)) }
                    if let v = sp.enableSystemProfiling { RowView(key: "SUEnableSystemProfiling", value: bool(v)) }
                    if let v = sp.sendProfileInfo { RowView(key: "SUSendProfileInfo", value: bool(v)) }
                    if let v = sp.enableJavaScript { RowView(key: "SUEnableJavaScript", value: bool(v)) }
                }
            )
        } else {
            return AnyView(EmptyView())
        }
    }

    // MARK: AppleScript & Siri Intents
    private var appleScriptSiriSection: some View {
        let ex = info.extra
        let siriApple = ex.appleScriptEnabled != nil
            || ex.scriptingDefinition != nil
            || !ex.userActivityTypes.isEmpty
            || !ex.intentsSupported.isEmpty
            || ex.safariExtensionCorrespondingIOSApp != nil
        return SectionView(
            L10n.t(.appleScriptSiri),
            subtitle: siriApple ? nil : "—"
        ) {
            if !siriApple {
                PlaceholderRow(text: L10n.t(.noAppleScript))
            } else {
                if let v = ex.appleScriptEnabled { RowView(key: "NSAppleScriptEnabled", value: bool(v)) }
                if let v = ex.scriptingDefinition { RowView(key: "OSAScriptingDefinition (.sdef)", value: v) }
                if !ex.userActivityTypes.isEmpty {
                    Divider().padding(.vertical, 2)
                    Text("NSUserActivityTypes")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ForEach(ex.userActivityTypes, id: \.self) { s in
                        RowView(key: "• ", value: s)
                    }
                }
                if !ex.intentsSupported.isEmpty {
                    Divider().padding(.vertical, 2)
                    Text("INIntentsSupported (Siri)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ForEach(ex.intentsSupported, id: \.self) { s in
                        RowView(key: "• ", value: s)
                    }
                }
                if let v = ex.safariExtensionCorrespondingIOSApp {
                    Divider().padding(.vertical, 2)
                    RowView(key: "SFSafariCorrespondingIOSAppBundleIdentifier", value: v)
                }
            }
        }
    }

    // MARK: iCloud 容器
    private var iCloudSection: some View {
        let ub = info.extra.ubiquitousContainers
        return SectionView(L10n.t(.icloud),
                           subtitle: ub.isEmpty ? "—" : "\(ub.count)") {
            if ub.isEmpty {
                PlaceholderRow(text: L10n.t(.noICloudContainer))
            } else {
                ForEach(Array(ub.enumerated()), id: \.offset) { i, c in
                    VStack(alignment: .leading, spacing: 4) {
                        // 容器标识作为标题, 突出显示
                        RowView(key: "Container Identifier", value: c.identifier)
                        ForEach(InfoPlistParser.flatten(c.config).sorted(by: { $0.0 < $1.0 }), id: \.0) { row in
                            RowView(key: row.0, value: row.1)
                        }
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.3)))
                    if i < ub.count - 1 { Spacer().frame(height: 4) }
                }
            }
        }
    }

    // MARK: 通知
    private var notificationsSection: some View {
        let ex = info.extra
        let any = (ex.userNotificationAlertStyle != nil
                   || ex.userNotificationsUsageDescription != nil
                   || ex.localNotificationUsageDescription != nil
                   || ex.remoteNotificationUsageDescription != nil)
        return SectionView(L10n.t(.notifications), subtitle: any ? nil : "—") {
            if !any {
                PlaceholderRow(text: L10n.t(.noNotificationKeys))
            } else {
                if let v = ex.userNotificationAlertStyle {
                    RowView(key: "NSUserNotificationAlertStyle", value: v)
                }
                if let v = ex.userNotificationsUsageDescription {
                    RowView(key: "NSUserNotificationsUsageDescription", value: v)
                }
                if let v = ex.localNotificationUsageDescription {
                    RowView(key: "NSLocalNotificationUsageDescription", value: v)
                }
                if let v = ex.remoteNotificationUsageDescription {
                    RowView(key: "NSRemoteNotificationUsageDescription", value: v)
                }
            }
        }
    }

    // MARK: 杂项开发/生命周期开关
    private var behaviorsSection: some View {
        let ex = info.extra
        let any = (ex.supportsSuddenTermination != nil
                   || ex.supportsAutomaticTermination != nil
                   || ex.lsRequiresCarbon != nil
                   || ex.lsRequiresNativeExecution != nil
                   || ex.lsMultipleInstancesProhibited != nil
                   || ex.lsHasLocalizedDisplayName != nil
                   || ex.lsFileQuarantineEnabled != nil
                   || ex.gpuEjectPolicy != nil
                   || ex.gpuSelectionPolicy != nil
                   || ex.itmsAppUsesNonExemptEncryption != nil)
        return SectionView(L10n.t(.behaviors),
                           subtitle: any ? nil : "—") {
            if !any {
                PlaceholderRow(text: L10n.t(.noSwitches))
            } else {
                if let v = ex.supportsSuddenTermination { RowView(key: "NSSupportsSuddenTermination", value: bool(v)) }
                if let v = ex.supportsAutomaticTermination { RowView(key: "NSSupportsAutomaticTermination", value: bool(v)) }
                if let v = ex.lsRequiresCarbon { RowView(key: "LSRequiresCarbon", value: bool(v)) }
                if let v = ex.lsRequiresNativeExecution { RowView(key: "LSRequiresNativeExecution", value: bool(v)) }
                if let v = ex.lsMultipleInstancesProhibited { RowView(key: "LSMultipleInstancesProhibited", value: bool(v)) }
                if let v = ex.lsHasLocalizedDisplayName { RowView(key: "LSHasLocalizedDisplayName", value: bool(v)) }
                if let v = ex.lsFileQuarantineEnabled { RowView(key: "LSFileQuarantineEnabled", value: bool(v)) }
                if let v = ex.gpuEjectPolicy { RowView(key: "GPUEjectPolicy", value: v) }
                if let v = ex.gpuSelectionPolicy { RowView(key: "GPUSelectionPolicy", value: v) }
                if let v = ex.itmsAppUsesNonExemptEncryption {
                    RowView(key: "ITSAppUsesNonExemptEncryption", value: bool(v))
                }
            }
        }
    }

    // MARK: 帮助 / 本地化 / Accent / Spotlight
    private var localizationSection: some View {
        let ex = info.extra
        let any = (ex.helpBookName != nil || ex.helpBookFolder != nil
                   || !ex.bundleLocalizations.isEmpty
                   || ex.allowMixedLocalizations != nil
                   || ex.accentColorName != nil || ex.mdItemKeywords != nil)
        return SectionView(L10n.t(.localization),
                           subtitle: any ? nil : "—") {
            if !any {
                PlaceholderRow(text: L10n.t(.noLocalizationKeys))
            } else {
                if let v = ex.helpBookName { RowView(key: "CFBundleHelpBookName", value: v) }
                if let v = ex.helpBookFolder { RowView(key: "CFBundleHelpBookFolder", value: v) }
                if !ex.bundleLocalizations.isEmpty {
                    RowView(key: "CFBundleLocalizations",
                            value: ex.bundleLocalizations.joined(separator: ", "))
                }
                if let v = ex.allowMixedLocalizations {
                    RowView(key: "CFBundleAllowMixedLocalizations", value: bool(v))
                }
                if let v = ex.accentColorName { RowView(key: "NSAccentColorName", value: v) }
                if let v = ex.mdItemKeywords { RowView(key: "MDItemKeywords (Spotlight)", value: v) }
            }
        }
    }

    // MARK: iOS 移植包字段
    private var iosPortSection: some View {
        let ex = info.extra
        let any = (!ex.uIDeviceFamily.isEmpty || ex.uiLaunchStoryboardName != nil
                   || ex.uiRequiresFullScreen != nil
                   || !ex.uiSupportedInterfaceOrientations.isEmpty
                   || ex.uiStatusBarStyle != nil
                   || !ex.uiBackgroundModes.isEmpty)
        return SectionView(L10n.t(.iosPortFields),
                           subtitle: any ? (info.isIOSPort ? "iOS" : "partial") : "—") {
            if !any {
                PlaceholderRow(text: L10n.t(.noIOSPortFields))
            } else {
                if !ex.uIDeviceFamily.isEmpty {
                    let labels: [Int: String] = [1: "iPhone", 2: "iPad", 3: "Apple TV", 4: "Apple Watch"]
                    RowView(key: "UIDeviceFamily",
                            value: ex.uIDeviceFamily.map { labels[$0] ?? "\($0)" }.joined(separator: ", "))
                }
                if let v = ex.uiLaunchStoryboardName {
                    RowView(key: "UILaunchStoryboardName", value: v)
                }
                if let v = ex.uiRequiresFullScreen {
                    RowView(key: "UIRequiresFullScreen", value: bool(v))
                }
                if !ex.uiSupportedInterfaceOrientations.isEmpty {
                    RowView(key: "UISupportedInterfaceOrientations",
                            value: ex.uiSupportedInterfaceOrientations.joined(separator: ", "))
                }
                if let v = ex.uiStatusBarStyle {
                    RowView(key: "UIStatusBarStyle", value: v)
                }
                if !ex.uiBackgroundModes.isEmpty {
                    RowView(key: "UIBackgroundModes",
                            value: ex.uiBackgroundModes.joined(separator: ", "))
                }
            }
        }
    }

    // MARK: Electron / 构建元数据 / 厂商
    private var buildMetadataSection: some View {
        let ex = info.extra
        let any = (ex.electronTeamID != nil || ex.sourceVersion != nil
                   || ex.requiredBuildHash != nil || ex.scmRevision != nil
                   || ex.appIdentifierPrefix != nil || ex.teamIdentifierPlist != nil
                   || ex.bundleSpokenName != nil || ex.vendorCode != nil
                   || ex.organizationIdentifier != nil
                   || ex.ctFontSuppressAutoDownload != nil
                    || ex.browserAuthenticationCapabilities != nil)
        return SectionView(L10n.t(.buildMetadata),
                           subtitle: any ? nil : "—") {
            if !any {
                PlaceholderRow(text: L10n.t(.noBuildMetadata))
            } else {
                if let v = ex.electronTeamID { RowView(key: "ElectronTeamID", value: v) }
                if let v = ex.sourceVersion { RowView(key: "SourceVersion", value: v) }
                if let v = ex.requiredBuildHash { RowView(key: "requiredBuildHash", value: v) }
                if let v = ex.scmRevision { RowView(key: "SCMRevision", value: v) }
                if let v = ex.appIdentifierPrefix { RowView(key: "AppIdentifierPrefix", value: v) }
                if let v = ex.teamIdentifierPlist { RowView(key: "TeamIdentifier (plist)", value: v) }
                if let v = ex.bundleSpokenName { RowView(key: "CFBundleSpokenName", value: v) }
                if let v = ex.vendorCode { RowView(key: "VendorCode", value: v) }
                if let v = ex.organizationIdentifier { RowView(key: "OrganizationIdentifier", value: v) }
                if let v = ex.ctFontSuppressAutoDownload {
                    RowView(key: "CTFontSuppressAutoDownload", value: bool(v))
                }
                 if let capabilities = ex.browserAuthenticationCapabilities {
                     Text("ASWebAuthenticationSessionWebBrowserSupportCapabilities").font(.caption).foregroundStyle(.secondary)
                     ForEach(InfoPlistParser.flatten(capabilities), id: \.0) { row in
                         RowView(key: row.0, value: row.1)
                     }
                }
            }
        }
    }

    // MARK: Bonjour 服务发现
    private var bonjourSection: some View {
        let ex = info.extra
        return SectionView(L10n.t(.bonjour),
                           subtitle: ex.bonjourServices.isEmpty ? "—" : "\(ex.bonjourServices.count)") {
            if ex.bonjourServices.isEmpty {
                PlaceholderRow(text: L10n.t(.noBonjour))
            } else {
                ForEach(ex.bonjourServices, id: \.self) { s in
                    // NSBonjourServices 值已是完整服务类型 (如 _http._tcp), 不再追加后缀
                    RowView(key: s, value: s)
                }
            }
        }
    }

    // MARK: helpers
    @ViewBuilder
    private func optionalBoolRow(_ key: String, _ value: Bool?) -> some View {
        if let value {
            RowView(key: key, value: value ? "YES" : "NO")
        }
    }

    private static let certDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private func bool(_ v: Bool?) -> String {
        switch v {
        case .some(true): return "YES"
        case .some(false): return "NO"
        case .none:        return "—"
        }
    }

    private func iso(_ d: Date) -> String {
        ISO8601DateFormatter().string(from: d)
    }

    private func formattedSize(_ bytes: UInt64) -> String {
        ByteSize.string(bytes)
    }

    /// 顶部版本徽章文本：`1.2.3` / `1.2.3 (456)` / `(456)`，按可用字段组合
    private func versionBadgeText() -> String {
        let v = info.bundleShortVersion
        let b = info.bundleVersion
        switch (v, b) {
        case let (v?, b?):     return "\(v) (\(b))"
        case let (v?, nil):    return v
        case let (nil, b?):    return "(\(b))"
        default:               return "—"
        }
    }

    private func badgeColor(for s: CodeSignInfo.SignedState) -> Color {
        switch s {
        case .signed:  return .green
        case .adhoc:   return .orange
        case .unsigned: return .red
        case .unknown: return .gray
        }
    }

    private func validityColor(_ v: CodeSignInfo.Validity) -> Color {
        switch v {
        case .valid: return .green
        case .invalid: return .red
        case .untested: return .gray
        }
    }

    private var shellQuotedPath: String {
        "'" + info.bundleURL.path.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func distributionColor(_ distribution: CodeSignInfo.Distribution) -> Color {
        switch distribution {
        case .devID:        return .orange
        case .macAppStore:  return .blue
        case .iosAppStore:  return .pink
        case .appleSystem:  return .teal
        case .unknown:      return .gray
        }
    }

    private func subBundleIcon(for kind: SubBundle.Kind) -> String {
        switch kind {
        case .framework: return "shippingbox"
        case .app:       return "app.gift"
        case .xpc:       return "antenna.radiowaves.left.and.right"
        case .kext:      return "externaldrive"
        case .plugin:    return "puzzlepiece.extension"
        case .loginItem: return "power"
        case .executable: return "terminal"
        case .systemExtension: return "puzzlepiece.extension"
        case .other:     return "shippingbox.fill"
        }
    }
}

// MARK: - Badge
private struct CompatibilitySection: View {
    let info: AppInfo
    @State private var targetArchitecture = "arm64"
    @State private var targetOS = ProcessInfo.processInfo.operatingSystemVersion

    private var architectures: [String] {
        Array(Set(info.architectures.map(\.name)).union(["arm64", "x86_64"])).sorted()
    }

    var body: some View {
        let slices = info.architectures.filter { $0.name == targetArchitecture }
        let plistKeys = ["LSMinimumSystemVersion", "LSMinimumSystemVersionByArchitecture"]
        let declared = [info.rawInfoPlist[plistKeys[0]] as? String, info.lsMinimumSystemVersionByArchitecture[targetArchitecture]]
        let target = "\(targetOS.majorVersion).\(targetOS.minorVersion).\(targetOS.patchVersion)"
        let buildVersions = slices.flatMap(\.builds).filter { $0.platform == "macOS" }.compactMap(\.minOS)
        let minimums = declared.compactMap { $0 } + buildVersions
        let tooNew = minimums.contains { version in
            let parts = version.split(separator: ".", omittingEmptySubsequences: false)
            let numbers = parts.compactMap { Int($0) }
            guard (1...3).contains(numbers.count), numbers.count == parts.count, numbers.allSatisfy({ $0 >= 0 }) else { return false }
            let padded = numbers + [0, 0]
            return (padded[0], padded[1], padded[2]) > (targetOS.majorVersion, targetOS.minorVersion, targetOS.patchVersion)
        }
        let linked = (info.dependencies?.entries ?? []).flatMap { entry in
            entry.references.filter { $0.architecture == targetArchitecture }.map { (entry.path, $0) }
        }
        let required = linked.filter { ![.weak, .lazy].contains($0.1.kind) }
        let problems = required.filter { [.missing, .archMismatch].contains($0.1.status) }
        let optional = linked.filter { [.weak, .lazy].contains($0.1.kind) }

        SectionView(L10n.t(.compatibility)) {
            Text(L10n.t(.compatibilityScope)).font(.caption).foregroundStyle(.secondary)
            Picker(L10n.t(.archShort), selection: $targetArchitecture) {
                ForEach(architectures, id: \.self) { Text($0).tag($0) }
            }
            HStack {
                Text(L10n.t(.targetMacOS))
                Spacer()
                TextField("15", value: $targetOS.majorVersion, format: .number.grouping(.never))
                    .frame(width: 42).accessibilityLabel(L10n.t(.majorVersion))
                Text(".")
                TextField("0", value: $targetOS.minorVersion, format: .number.grouping(.never))
                    .frame(width: 42).accessibilityLabel(L10n.t(.minorVersion))
                Text(".")
                TextField("0", value: $targetOS.patchVersion, format: .number.grouping(.never))
                    .frame(width: 42).accessibilityLabel(L10n.t(.patchVersion))
            }.textFieldStyle(.roundedBorder)
            if targetOS.majorVersion < 1 || targetOS.minorVersion < 0 || targetOS.patchVersion < 0 {
                Text(L10n.t(.invalidTargetOS)).font(.caption).foregroundStyle(.orange)
            } else if info.architectures.isEmpty {
                Text(L10n.t(.unknownArch)).foregroundStyle(.secondary)
            } else if slices.isEmpty {
                Label(L10n.t(.compatibilityNoSlice), systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
            } else {
                ForEach(Array(zip(plistKeys, declared)), id: \.0) { key, value in
                    if let value { RowView(key: key, value: value) }
                }
                ForEach(Array(slices.flatMap(\.builds).enumerated()), id: \.offset) { _, build in
                    RowView(key: build.platform, value: "minos: \(build.minOS ?? "—")")
                }
                if tooNew {
                    Label("\(L10n.t(.compatibilityTooOld)): \(target)", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                }
                if slices.flatMap(\.builds).contains(where: { $0.platform != "macOS" }) {
                    Text(L10n.t(.compatibilityOtherPlatform)).font(.caption).foregroundStyle(.secondary)
                }
                if !problems.isEmpty {
                    DisclosureGroup("\(L10n.t(.compatibilityDependencyIssues)) (\(problems.count))") {
                        ForEach(Array(problems.enumerated()), id: \.offset) { _, item in
                            RowView(key: item.0, value: L10n.t(item.1.status.label))
                        }
                    }
                }
                let unverified = required.filter { [.system, .unverified].contains($0.1.status) }.count
                if unverified > 0 { RowView(key: L10n.t(.compatibilityUnverifiedDeps), value: "\(unverified)") }
                if !optional.isEmpty {
                    DisclosureGroup("\(L10n.t(.compatibilityOptionalDeps)) (\(optional.count))") {
                        ForEach(Array(optional.enumerated()), id: \.offset) { _, item in
                            RowView(key: item.0, value: L10n.t(item.1.status.label))
                        }
                    }
                }
            }
        }
    }
}

private struct ComponentInspector<Content: View>: View {
    let parent: URL
    let bookmark: Data?
    let component: SubBundle
    @ViewBuilder let content: (ComponentDetails) -> Content

    @Environment(\.dismiss) private var dismiss
    @State private var details: ComponentDetails?
    @State private var finished = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(component.relativePath).font(.headline).textSelection(.enabled)
                Spacer()
                Button(L10n.t(.close)) { dismiss() }.keyboardShortcut(.cancelAction)
            }
            if let details {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) { content(details) }
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else if finished {
                Label(L10n.t(.componentUnreadable), systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            } else {
                ProgressView(L10n.t(.componentLoading))
            }
        }
        .padding(20)
        .frame(width: 720, height: 560, alignment: .topLeading)
        .onAppear {
            let path = component.relativePath
            let kind = component.kind
            let bookmark = bookmark
            let parent = parent
            DispatchQueue.global(qos: .userInitiated).async {
                var stale = false
                let root = bookmark.flatMap {
                    try? URL(resolvingBookmarkData: $0, options: [.withSecurityScope, .withoutUI],
                             relativeTo: nil, bookmarkDataIsStale: &stale)
                } ?? parent
                let access = root.startAccessingSecurityScopedResource()
                let result = SubBundleScanner.inspect(parent: root, path: path, kind: kind)
                if access { root.stopAccessingSecurityScopedResource() }
                DispatchQueue.main.async {
                    details = result
                    finished = true
                }
            }
        }
    }
}

struct Badge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.25)))
            .overlay(Capsule().stroke(color.opacity(0.6), lineWidth: 1))
            .foregroundStyle(color)
    }
}

// MARK: - DocumentTypeRowView
/// 单个文档类型的卡片列表项：类型名 + 角色 badge，下面更小字号显示子信息。
struct DocumentTypeRowView: View {
    let doc: [String: Any]

    private var name: String   { (doc["CFBundleTypeName"] as? String) ?? "—" }
    private var role: String?  { doc["CFBundleTypeRole"] as? String }
    private var icon: String?  { doc["CFBundleTypeIconFile"] as? String }
    private var rank: String?  { doc["LSHandlerRank"] as? String }
    private var contentTypes: [String] {
        (doc["LSItemContentTypes"] as? [String])
            ?? (doc["LSItemContentTypes"] as? [Any]).map { $0.map { InfoPlistParser.describe($0) } }
            ?? []
    }
    private var extensions: [String] {
        (doc["CFBundleTypeExtensions"] as? [String]) ?? []
    }

    private func roleColor(_ r: String) -> Color {
        switch r.lowercased() {
        case "editor":    return .blue
        case "viewer":    return .gray
        case "shell":     return .purple
        case "qlgenerator","generator": return .indigo
        case "none":      return .secondary
        default:          return .orange
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // 头部行：文档图标 + 名称 + 角色 badge
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: icon.map { _ in "doc.richtext" } ?? "doc.text")
                    .foregroundStyle(.tint)
                    .font(.body)
                Text(name)
                    .font(.system(.body, design: .default).bold())
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(name)
                if let r = role {
                    Spacer()
                    Text(r)
                        .font(.caption2.bold())
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(roleColor(r).opacity(0.2)))
                        .foregroundStyle(roleColor(r))
                }
            }

            // 子信息行 —— 用更小字号、灰色调表达
            VStack(alignment: .leading, spacing: 3) {
                if !extensions.isEmpty {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(L10n.t(.extName)).font(.caption).foregroundStyle(.tertiary)
                            .frame(width: 70, alignment: .leading)
                        Text(extensions.map { ".\($0)" }.joined(separator: "  "))
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
                if !contentTypes.isEmpty {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("UTIs").font(.caption).foregroundStyle(.tertiary)
                            .frame(width: 70, alignment: .leading)
                        Text(contentTypes.joined(separator: ", "))
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .lineLimit(2)
                    }
                }
                if let rank = rank {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(L10n.t(.prioKey)).font(.caption).foregroundStyle(.tertiary)
                            .frame(width: 70, alignment: .leading)
                        Text(rank)
                            .font(.system(.caption, design: .monospaced))
                    }
                }
                if let icon = icon {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(L10n.t(.iconFile)).font(.caption).foregroundStyle(.tertiary)
                            .frame(width: 70, alignment: .leading)
                        Text(icon)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
            }
            .padding(.leading, 24)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.25)))
    }
}
