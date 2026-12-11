import Foundation

// MARK: - 运行时本地化 (zh / en)

/// 极简的运行时字符串本地化表。
/// 设置面板切换语言时，AppState.language 改变 -> 所有依赖 L10n 的视图刷新。
enum L10n {

    /// 已支持的 key，与下面两张表一一对应。
    enum Key: String {
        // 设置 / 关于 / 帮助
        case settings
        case general
        case about
        case help
        case more
        case recentApps
        case recentAppsEnabled
        case recentAppsHint
        case removeRecent
        case clearRecentApps
        case recentValid
        case recentMissing
        case recentInvalid
        case language
        case theme
        case langSystem
        case langZh
        case langEn
        case themeSystem
        case themeLight
        case themeDark
        case close
        // 顶部工具栏 / 通用
        case appName
        case openApp
        case clear
        case revealInFinder
        case copySummary
        case copyJSON
        case copyEntitlementsXML
        case search
        case searchPlaceholder
        case searchResults
        case searchLimit
        case jumpToSection
        case noSearchResults
        case placeholderOpen
        case placeholderDrop
        case placeholderRelease
        case placeholderPick
        // 头部徽标
        case badgeIsolated
        case badgeNoQuarantine
        case badgeAgentApp
        case badgeBackground
        case badgeIOSPort
        case badgeSandboxed
        case badgeNoSandbox
        case badgeStrictFail
        // 分区标题
        case basicInfo
        case iconTitle
        case iconSource
        case iconFileLabel
        case iconFileSizeLabel
        case iconMaxSizeLabel
        case iconAlphaLabel
        case iconColorSpaceLabel
        case iconAlphaYes
        case iconAlphaNo
        case iconAlphaUnknown
        case iconKindICNS
        case iconKindPNG
        case iconKindJPEG
        case iconKindTIFF
        case iconKindGIF
        case iconKindAssetCatalog
        case iconKindSystem
        case iconKindUnknown
        case iconDeclaredLabel
        case iconDeclaredFileMissing
        case iconStandardSizes
        case iconStandardNote
        case iconRecommendedSummary
        case iconSizePresentHelp
        case iconSizeMissingHelp
        case iconSizeUnknownHelp
        case iconSizeUnknown
        case iconResources
        case iconNoResources
        case iconAssetCatalogNote
        case iconAssetCatalogMixedNote
        case iconFallbackNote
        case iconPreviewHelp
        case iconPreviewTitle
        case iconPreviewHint
        case iconPreviewSourceLabel
        case iconPreviewTargetLabel
        case iconPreviewBodyLabel
        case iconPreviewNoSource
        case iconPreviewExact
        case iconPreviewUpscaled
        case iconPreviewDownscaled
        case iconPreviewUnknown
        case iconPreviewDashedNote
        case runtime
        case architectures
        case documentTypes
        case urlSchemes
        case privacy
        case privacyManifests
        case privacyTracking
        case privacyAccessedAPIs
        case privacyReasons
        case privacyCollectedData
        case privacyDataLinked
        case privacyDataPurposes
        case privacyTrackingDomains
        case noPrivacyManifest
        case masReceipt
        case ats
        case quarantine
        case xattrs
        case codeSigning
        case entitlements
        case subBundles
        case launchAgents
        case sparkle
        case appleScriptSiri
        case icloud
        case notifications
        case behaviors
        case localization
        case iosPortFields
        case buildMetadata
        case bonjour
        case fileInfo
        case sizeBreakdown
        // 文件树 / 经典结构
        case bundleTree
        case treeOmitted
        case treeTruncated
        case bundleScanIncomplete
        case treeCopyPath
        case treeExpandCommon
        case treeExpandAll
        case treeCollapseAll
        case treeFileUnit
        case treemapTitle
        case treeModeTreemap
        case treeModeTree
        case treeModeBoth
        case treeModeHint
        case treemapHint
        case treemapColorHint
        case treemapNoData
        case showFileTree
        case twoColumnReport
        case showFileTreeHint
        case hideFileTree
        case helpTabBadges
        case helpTabStructure
        case helpStructureIntro
        case structureGroupContainer
        case structureGroupSignature
        case structureGroupResources
        // 经典结构角色
        case roleBundleRoot
        case roleBundleRootDesc
        case roleContents
        case roleContentsDesc
        case roleMacOS
        case roleMacOSDesc
        case roleExecutable
        case roleExecutableDesc
        case roleResources
        case roleResourcesDesc
        case roleFrameworks
        case roleFrameworksDesc
        case roleSharedFrameworks
        case roleSharedFrameworksDesc
        case rolePlugIns
        case rolePlugInsDesc
        case roleXPCServices
        case roleXPCServicesDesc
        case roleHelpers
        case roleHelpersDesc
        case roleLibrary
        case roleLibraryDesc
        case roleCodeSignature
        case roleCodeSignatureDesc
        case roleCodeResources
        case roleCodeResourcesDesc
        case roleInfoPlist
        case roleInfoPlistDesc
        case rolePkgInfo
        case rolePkgInfoDesc
        case roleEmbeddedProfile
        case roleEmbeddedProfileDesc
        case rolePrivacyManifest
        case rolePrivacyManifestDesc
        case roleLocalization
        case roleLocalizationDesc
        case roleAssetCatalog
        case roleAssetCatalogDesc
        case roleIcon
        case roleIconDesc
        case roleReceipt
        case roleReceiptDesc
        case roleWrapper
        case roleWrapperDesc
        // 版本对比
        case compareVersions
        case compareWindowTitle
        case cmpOldVersion
        case cmpNewVersion
        case cmpPickApp
        case cmpChange
        case cmpDropHint
        case cmpReadyHint
        case cmpAnalyzing
        case cmpSwap
        case cmpIdentitySame
        case cmpIdentityLikely
        case cmpIdentityUncertain
        case cmpIdentityHint
        case cmpForceCompare
        case cmpEvidence
        case cmpConcerns
        case cmpSimilarity
        case cmpChangedUnit
        case cmpDifferences
        case cmpSizeDelta
        case cmpCaution
        case cmpShowUnchanged
        case cmpNoChanges
        case cmpNoResults
        case cmpHighlights
        case cmpEffectiveMinimumOS
        case cmpNoHighlights
        case cmpCopyReport
        case cmpCopyMarkdown
        case cmpUnverifiedCount
        case largestFiles
        case cmpSizeAttribution
        case cmpByDirectory
        case cmpLargestGrowth
        case cmpLargestReduction
        case signatureFailureDetails
        case signatureResourceAdded
        case signatureResourceAltered
        case signatureResourceMissing
        case signatureResourceSideband
        case signatureResourceRecursive
        case signatureFailedComponent
        case componentDetails
        case componentDependencyScope
        case componentUnreadable
        case componentLoading
        case compatibility
        case compatibilityScope
        case targetMacOS
        case majorVersion
        case minorVersion
        case patchVersion
        case invalidTargetOS
        case compatibilityNoSlice
        case compatibilityTooOld
        case compatibilityOtherPlatform
        case compatibilityDependencyIssues
        case compatibilityUnverifiedDeps
        case compatibilityOptionalDeps
        case rescanApp
        case inspectionFailed
        case dropPairHint
        case saveSnapshot
        case savingSnapshot
        case openSnapshot
        case snapshotSaved
        case snapshotSaveFailed
        case snapshotUnreadable
        case snapshotCaptured
        case cmpBundleFiles
        case cmpContentUnverified
        case cmpUnreadableApp
        case cmpFilterPlaceholder
        case cmpIdentity
        case cmpSize
        case cmpStructure
        case cmpPlist
        case cmpFileCount
        case cmpSandbox
        case cmpForced
        case cmpEvidenceBundleID
        case cmpEvidenceTeam
        case cmpEvidenceCert
        case cmpEvidenceName
        case cmpEvidenceNameSimilar
        case cmpEvidenceExec
        case cmpEvidenceStructure
        case cmpConcernBundleID
        case cmpConcernTeam
        case cmpConcernDistribution
        case cmpConcernName
        case cmpConcernExec
        case cmpConcernStructure
        case cmpConcernSigning
        case rawPlist
        case rawCodesign
        // 文档类型 row inner
        case extName
        case prioLogo
        case utis
        case prioKey
        case iconFile
        // 隐私 / 计数提示
        case noneDocType
        case noneXattrs
        // CLI/其它
        case invalidApp
        case fileMissing
        case analyzing
        // RowView / 按钮通用
        case copyValue
        case copyKeyValue
        // 基本信息区
        case execPath
        // 架构区
        case buildToolchain
        case noExecOrIntelSlice
        case sliceSize
        case offsetInFat
        case nonFat
        case machOMinOS
        case lsMinByArch
        case plistHealth
        case plistPath
        case plistFormat
        case missingKeys
        case invalidPlistKeys
        case executableDeclared
        case executableCandidate
        case executableMissing
        case executableExists
        case codeSignatureResources
        case healthOK
        case healthIssues
        case warnMissingPlistKeys
        case warnNoExecutable
        case dependencies
        case depTotal
        case depSystem
        case depMissing
        case depWeak
        case depArchMismatch
        case depUnverified
        case dylibCurrentVersion
        case dylibCompatibilityVersion
        case cpuSubtype
        case depOk
        case depRPaths
        case showAllDeps
        case warnDepsMissing
        case warnDepsArch
        case noDependencies
        // URL Scheme
        case noUrlScheme
        // 隐私
        case noUsageDescription
        // ATS
        case noATS
        // Quarantine
        case rawValue
        case downloadAgent
        case downloadUUID
        case timestampHex
        case downloadTime
        case copyRemoveCmd
        case pasteToRemoveHint
        case noQuarantineHint
        // 代码签名
        case signState
        case validity
        case strictValidation
        case notarization
        case consistencyCheck
        case consistencyBundleID
        case consistencyTeamID
        case hardenedRuntime
        case libraryValidation
        case match
        case mismatch
        case warnBundleIDMismatch
        case warnTeamIDPlistMismatch
        case warnNoHardenedRuntime
        case warnNoLibraryValidation
        case copyCodesignCmd
        case copySpctlCmd
        case pasteToVerifyHint
        case authorityChain
        case certDetails
        case certIssuer
        case certValidity
        case certFingerprint
        case certExpired
        case certExpiringSoon
        case noEntitlements
        case riskCount
        case riskDisableLibraryValidation
        case riskUnsignedExecMemory
        case riskDyldEnv
        case riskGetTaskAllow
        case riskDebugger
        case riskAllowJIT
        case riskDisableExecPageProtection
        case riskTempException
        // 文件信息
        case fullPath
        case resolvedPath
        case systemLocation
        case systemLocationHint
        case totalSize
        case modifiedTime
        case createdTime
        case permissionsOctal
        // 子 bundle 版本
        case versionLabel
        case archShort
        case warnSubInvalid
        case warnSubStrict
        case warnTeamMismatch
        case warnArchMismatch
        // 各区空状态
        case noAppleScript
        case noICloudContainer
        case noNotificationKeys
        case noSwitches
        case noLocalizationKeys
        case noIOSPortFields
        case noBuildMetadata
        // 打开面板
        case pickAppPanelTitle
        // 通用单位
        case bytesUnit
        // Bonjour
        case noBonjour
        // flags
        case flagsRaw
        case flagsDecoded
        case emptyPlaceholder
        // 头部徽章 tooltip
        case unknownArch
        case goArchSection
        case goQuarantineSection
        case goCodeSignSection
        case goEntitlementsSection
        // 关于面板
        case openInBrowser
        case repository
        case license
        // 帮助页 - 分区标题
        case helpNotarizationTitle
        case helpSandboxTitle
        case helpQuarantineTitle
        case helpValidityTitle
        case helpBadgesTitle
        // 帮助页 - 公证状态说明
        case helpNotarizedTitle
        case helpNotarizedDesc
        case helpDevIDTitle
        case helpDevIDDesc
        case helpMASTitle
        case helpMASDesc
        case helpIOSStoreTitle
        case helpIOSStoreDesc
        case helpAppleSystemTitle
        case helpAppleSystemDesc
        case helpNotNotarizedTitle
        case helpNotNotarizedDesc
        // 帮助页 - 沙盒
        case helpSandboxedTitle
        case helpSandboxedDesc
        case helpNoSandboxTitle
        case helpNoSandboxDesc
        // 帮助页 - 隔离
        case helpQuarantinedTitle
        case helpQuarantinedDesc
        case helpNoQuarantineTitle
        case helpNoQuarantineDesc
        // 帮助页 - 签名有效性
        case helpBasicValidTitle
        case helpBasicValidDesc
        case helpInvalidTitle
        case helpInvalidDesc
        case helpUntestedTitle
        case helpUntestedDesc
        case helpStrictValidTitle
        case helpStrictValidDesc
        // 帮助页 - 其它标识
        case helpAgentAppTitle
        case helpAgentAppDesc
        case helpBackgroundTitle
        case helpBackgroundDesc
        case helpIOSPortTitle
        case helpIOSPortDesc
        // CLI / 复制摘要 通用
        case cliPath
        case cliVersion
        case cliMinOS
        case cliSDK
        case cliPlistKeys
        case cliArchs
        case cliPlatforms
        case cliCopyright
        case cliUrlSchemes
        case cliDocTypes
        case cliSign
        case cliSandbox
        case cliSandboxYes
        case cliSandboxNo
        case cliPrivacy
        case cliATS
        case cliElectron
        case cliFormAgent
        case cliFormBackground
        case cliFormIOSPort
        case cliSparkle
        case cliAuthority
        case cliEntitlementsCount
        case cliEntitlementsNone
        case cliQuarantine
        case cliQuarantineNone
        case cliXattrs
        case cliSubBundles
        case cliMore
        case cliFileSize
        case cliFlagsDecoded
        case cliFlagsRaw
        case cliSignFlags
        case cliDays
        case cliSeconds
        case cliDownloadTime
        case cliICloudContainers
        case discloseRawXml
        case disclosePlistAll
        case discloseCodesignDetail
        case entryUnit
        case sandboxEnabled
        case sandboxDisabled
        case emptyDesc
        case atsNone
        case dayUnit
        case secUnit
        // SignedState
        case ssSigned
        case ssAdhoc
        case ssUnsigned
        case ssUnknown
        // Validity
        case vValid
        case vInvalid
        case vUntested
        case strictPass
        case strictFail
        case strictUntested
        // Notarization
        case nNotarized
        case nDevID
        case nMAS
        case nIOSStore
        case nAppleSystem
        case nNotNotarized
        case nUnknown
        case nUnverified
        case nNotApplicable
        case distribution
        case stapledTicket
        case secureTimestamp
        case designatedRequirement
        case sandboxUnknown
        // 错误/占位
        case errSecStaticCode
        case errSecCodeCopySign
        case unknownCert
        case unsignedDetail
        case emptyPlaceholder2
        case unreadablePlaceholder
        // PrivacyReader 中文标题
        case pContacts
        case pCalendars
        case pCalendarsFull
        case pReminders
        case pRemindersFull
        case pLocation
        case pLocationAlways
        case pLocationWhenInUse
        case pLocationBoth
        case pLocationDefaultReduced
        case pCamera
        case pMicrophone
        case pAudioCapture
        case pBluetoothAlways
        case pBluetoothPeripheral
        case pHealthShare
        case pHealthClinical
        case pHealthUpdate
        case pHomeKit
        case pMotion
        case pExtension
        case pAppleMusic
        case pPhotoLibrary
        case pPhotoLibraryAdd
        case pCameraReaction
        case pSpeechRecognition
        case pSiri
        case pFilesDownloaded
        case pAppleEvents
        case pSystemAdministration
        case pVideoAccount
        case pCameraCapture
        case pFaceID
        case pSystemExtension
        case pScreenCapture
        case pFileProvider
        case pUserNotifications
        case pLocalNotifications
        case pRemoteNotifications
        case pAutoFill
        case pUpdateSecurityPolicy
        case pLocationTemporary
        case pContactsAdd
        case pContactsCard
        case pInputAssistant
        case pDesktop
        case pDocuments
        case pDownloads
        case pNetworkVolumes
        case pRemovable
        case pServices
        // Fallback 助词
        case pAlways
        case pWhenInUse
    }

    /// 中文表
    private static let zh: [Key: String] = [
        .settings: "设置", .about: "关于 SwiftLens", .help: "帮助", .more: "更多", .language: "语言", .theme: "主题",
        .general: "通用",
        .recentApps: "最近打开", .recentAppsEnabled: "记录最近打开的 app",
        .recentAppsHint: "仅保存在本机；使用安全作用域书签在重启后保持只读访问。",
        .removeRecent: "移除单项", .clearRecentApps: "清空最近打开",
        .recentValid: "有效", .recentMissing: "已失效", .recentInvalid: "无效",
        .langSystem: "跟随系统", .langZh: "中文", .langEn: "English",
        .themeSystem: "跟随系统", .themeLight: "浅色", .themeDark: "深色",
        .close: "关闭",
        .appName: "SwiftLens", .openApp: "打开 .app", .clear: "清空",
        .revealInFinder: "在访达中显示", .copySummary: "复制摘要",
        .copyJSON: "复制 JSON", .copyEntitlementsXML: "复制 Entitlements XML",
        .search: "搜索", .searchPlaceholder: "搜索 Info.plist、entitlements、子 bundle、文件树、依赖…",
        .searchResults: "搜索结果", .noSearchResults: "没有匹配结果",
        .searchLimit: "只显示前 300 项，请缩小搜索范围。", .jumpToSection: "跳到分区",
        .placeholderOpen: "拖入 .app 到此处", .placeholderDrop: "拖入 .app 到此处",
        .placeholderRelease: "松开以加载", .placeholderPick: "或点击右上角 “打开 .app” 选择",
        .badgeIsolated: "已隔离", .badgeNoQuarantine: "无隔离",
        .badgeAgentApp: "Agent App (无 Dock)", .badgeBackground: "仅后台 (Background)",
        .badgeIOSPort: "iOS 移植包",
        .badgeSandboxed: "沙盒应用", .badgeNoSandbox: "非沙盒", .badgeStrictFail: "严格验证未通过",
        .basicInfo: "基本信息",
        .iconTitle: "图标",
        .iconSource: "来源", .iconFileLabel: "文件", .iconFileSizeLabel: "文件大小",
        .iconMaxSizeLabel: "最大尺寸", .iconAlphaLabel: "透明通道", .iconColorSpaceLabel: "色彩空间",
        .iconAlphaYes: "包含", .iconAlphaNo: "不包含", .iconAlphaUnknown: "未知",
        .iconKindICNS: "ICNS 图标文件", .iconKindPNG: "PNG 图片", .iconKindJPEG: "JPEG 图片",
        .iconKindTIFF: "TIFF 图片", .iconKindGIF: "GIF 图片",
        .iconKindAssetCatalog: "Assets.car 资产目录", .iconKindSystem: "系统渲染图标",
        .iconKindUnknown: "未知格式",
        .iconDeclaredLabel: "Info.plist 声明", .iconDeclaredFileMissing: "声明的图标文件未找到",
        .iconStandardSizes: "图标资源尺寸",
        .iconStandardNote: "图标资源通常覆盖 16–512 pt 的 @1x / @2x 版本。",
        .iconRecommendedSummary: "macOS 推荐图标（经典 .icns 网格）：1024 × 1024 px 画布 · 824 × 824 px 主体 · 四周 100 px 透明边距 · 185.4 px 连续曲率圆角。",
        .iconSizePresentHelp: "图标资源中包含该像素尺寸",
        .iconSizeMissingHelp: "图标资源中没有该像素尺寸",
        .iconSizeUnknownHelp: "无法逐尺寸枚举，仅显示系统渲染结果",
        .iconSizeUnknown: "无法枚举",
        .iconResources: "图标资源", .iconNoResources: "未解析到可枚举的图标尺寸资源。",
        .iconAssetCatalogNote: "图标编译在 Assets.car 中，无法直接枚举各尺寸；上方尺寸状态基于系统渲染图标，仅供参考。",
        .iconAssetCatalogMixedNote: "该应用还包含 Assets.car；ICNS 中未找到的尺寸可能由资产目录提供，无法直接枚举。",
        .iconFallbackNote: "未找到独立图标文件，显示的是系统渲染图标，原始尺寸未知。",
        .iconPreviewHelp: "点击在 Finder 中显示图标文件",
        .iconPreviewTitle: "尺寸预览",
        .iconPreviewHint: "点击按该尺寸预览图标",
        .iconPreviewSourceLabel: "实际资源", .iconPreviewTargetLabel: "当前画布",
        .iconPreviewBodyLabel: "推荐主体",
        .iconPreviewNoSource: "无可用资源",
        .iconPreviewExact: "资源与当前画布尺寸精确匹配。",
        .iconPreviewUpscaled: "资源小于当前画布尺寸，预览为放大效果。",
        .iconPreviewDownscaled: "资源大于当前画布尺寸，预览为缩小效果。",
        .iconPreviewUnknown: "原始尺寸无法确认，预览仅供参考。",
        .iconPreviewDashedNote: "虚线圆角框表示 macOS 推荐主体（824 / 1024）。",
        .runtime: "运行环境 & 部署",
        .architectures: "架构 (Mach-O)", .documentTypes: "文档类型 (CFBundleDocumentTypes)",
        .urlSchemes: "URL Schemes", .privacy: "隐私权限描述 (TCC Usage Descriptions)",
        .privacyManifests: "隐私清单 (PrivacyInfo.xcprivacy)",
        .privacyTracking: "跟踪", .privacyAccessedAPIs: "访问的 API",
        .privacyReasons: "原因", .privacyCollectedData: "收集的数据类型",
        .privacyTrackingDomains: "跟踪域名", .noPrivacyManifest: "未发现 PrivacyInfo.xcprivacy",
        .masReceipt: "App Store 收据",
        .ats: "网络安全 / ATS · Electron", .quarantine: "Quarantine 隔离标记",
        .xattrs: "扩展属性 (xattrs)", .codeSigning: "代码签名 (Code Signing)",
        .entitlements: "Entitlements 权限", .subBundles: "内嵌子 bundle",
        .launchAgents: "启动项 (Launch Agents / Daemons)",
        .sparkle: "Sparkle 自动更新", .appleScriptSiri: "AppleScript / Siri / Intents",
        .icloud: "iCloud (NSUbiquitousContainers)", .notifications: "通知 (Notifications)",
        .behaviors: "杂项开关 (生命周期 / 加密合规 / GPU)",
        .localization: "帮助 / 本地化 / Accent / Spotlight",
        .iosPortFields: "iOS 移植包字段 (UI* 键)", .buildMetadata: "Electron / 构建元数据 / 厂商",
        .bonjour: "Bonjour 服务发现 (NSBonjourServices)",
        .fileInfo: "文件信息", .rawPlist: "Info.plist 完整内容", .rawCodesign: "codesign 原始输出",
        .sizeBreakdown: "体积构成",
        // 文件树 / 经典结构
        .bundleTree: "文件树",
        .treeOmitted: "其余未展开项",
        .treeTruncated: "文件数量过多，仅列出部分条目；体积统计仍为完整值。",
        .bundleScanIncomplete: "有文件或目录无法读取，体积、文件数及差异结果可能不完整。",
        .treeCopyPath: "复制相对路径",
        .treeExpandCommon: "展开常用", .treeExpandAll: "展开所有",
        .treeCollapseAll: "全部折叠", .treeFileUnit: "个文件",
        .treemapTitle: "体积面积图",
        .treeModeTreemap: "仅面积图", .treeModeTree: "仅文件树", .treeModeBoth: "面积图 + 文件树",
        .treeModeHint: "选择文件树与面积图的显示方式",
        .treemapHint: "面积与体积成正比。悬停查看路径，点击在 Finder 中显示。",
        .treemapColorHint: "颜色按结构类型固定：macOS / 可执行文件为蓝色，Resources 为橙色，PlugIns / XPC / Helpers 为绿色，Frameworks 为紫色，签名相关为青色；其他分支按路径取色并避免同层重复。子项沿用父分支色相并逐级变浅。",
        .treemapNoData: "没有可用于绘制面积图的体积数据。",
        .showFileTree: "显示文件树", .hideFileTree: "隐藏文件树",
        .twoColumnReport: "两列视图",
        .showFileTreeHint: "关闭后主面板不再展示文件树，可随时在「更多」菜单或此处重新开启。",
        .helpTabBadges: "徽章说明", .helpTabStructure: "经典结构",
        .helpStructureIntro: "macOS .app 的标准组成。文件树中带标注的条目与这里一一对应，重要的结构说明也直接显示在树中。",
        .structureGroupContainer: "容器与代码", .structureGroupSignature: "签名与元数据",
        .structureGroupResources: "资源与隐私",
        .roleBundleRoot: "应用包", .roleBundleRootDesc: "应用包根目录；macOS 从这里读取 Contents/ 与顶层签名信息。",
        .roleContents: "标准容器", .roleContentsDesc: "macOS 应用的标准布局：Info.plist、可执行文件、资源与内嵌代码都在这里。",
        .roleMacOS: "可执行文件目录", .roleMacOSDesc: "存放 CFBundleExecutable 指定的主可执行文件及辅助二进制。",
        .roleExecutable: "主可执行文件", .roleExecutableDesc: "Info.plist 中 CFBundleExecutable 指向的 Mach-O，是应用启动时真正运行的二进制。",
        .roleResources: "资源目录", .roleResourcesDesc: "图片、声音、字符串、nib、图标与资源目录等运行时数据。",
        .roleFrameworks: "内嵌框架", .roleFrameworksDesc: "随应用分发的私有 framework / dylib，通常各自带独立签名。",
        .roleSharedFrameworks: "共享框架", .roleSharedFrameworksDesc: "供主程序与其内嵌组件（XPC、插件）共用的 framework。",
        .rolePlugIns: "插件", .rolePlugInsDesc: "可加载插件：扩展、Quick Look 生成器、偏好面板等。",
        .roleXPCServices: "XPC 服务", .roleXPCServicesDesc: "按需启动的沙盒辅助服务，用于隔离任务或跨权限边界。",
        .roleHelpers: "辅助程序", .roleHelpersDesc: "主应用调用的 helper app 或命令行工具。",
        .roleLibrary: "库与运行时资源", .roleLibraryDesc: "应用专用支持文件：LaunchAgents、登录项、脚本、配置描述文件等。",
        .roleCodeSignature: "签名资源", .roleCodeSignatureDesc: "bundle 相对签名：资源封印清单与逐文件规则。",
        .roleCodeResources: "资源封印", .roleCodeResourcesDesc: "CodeResources 记录每个被封签文件的哈希和签名规则，是签名完整性的一部分。",
        .roleInfoPlist: "应用元数据", .roleInfoPlistDesc: "声明身份、版本、可执行文件名、文档类型等；系统启动应用时首先读取。",
        .rolePkgInfo: "经典包类型", .rolePkgInfoDesc: "旧式 8 字节标记：4 字节包类型（APPL）+ 4 字节签名（常见 ????）。",
        .roleEmbeddedProfile: "描述文件", .roleEmbeddedProfileDesc: "Developer ID / App Store 分发的 provisioning profile，含 entitlements 与证书链。",
        .rolePrivacyManifest: "隐私清单", .rolePrivacyManifestDesc: "声明收集的数据、跟踪行为与 Required Reason API。",
        .roleLocalization: "本地化资源", .roleLocalizationDesc: "*.lproj 保存单一语言的字符串、nib 与 .stringsdict。",
        .roleAssetCatalog: "资源目录编译产物", .roleAssetCatalogDesc: "编译后的 Assets.car：图片、颜色、符号与应用图标。",
        .roleIcon: "图标文件", .roleIconDesc: "CFBundleIconFile / CFBundleIconName 引用的 .icns 图标。",
        .roleReceipt: "App Store 收据", .roleReceiptDesc: "_MASReceipt/receipt 证明应用来自 Mac App Store。",
        .roleWrapper: "iOS 移植包", .roleWrapperDesc: "Wrapper/<name>.app 是 iPhone / iPad 应用的包结构，可在 Apple 芯片上运行。",
        // 版本对比
        .compareVersions: "版本对比…", .compareWindowTitle: "版本对比",
        .cmpOldVersion: "旧版本", .cmpNewVersion: "新版本",
        .cmpPickApp: "选择 .app", .cmpChange: "更换",
        .cmpDropHint: "拖入 .app，或点击选择",
        .cmpReadyHint: "选择两个不同版本的 .app 开始对比。Bundle ID 或应用名变化也能识别。",
        .cmpAnalyzing: "正在分析两个版本…",
        .cmpSwap: "交换新旧版本",
        .cmpIdentitySame: "确认同一软件", .cmpIdentityLikely: "很可能是同一软件",
        .cmpIdentityUncertain: "无法确认是同一软件",
        .cmpIdentityHint: "通过签名、可执行文件名、应用名与内嵌结构综合判断。若确认无误，可以强制对比。",
        .cmpForceCompare: "仍然对比",
        .cmpEvidence: "判定依据", .cmpConcerns: "疑点", .cmpSimilarity: "相似度",
        .cmpChangedUnit: "处变化", .cmpDifferences: "处差异", .cmpSizeDelta: "体积变化",
        .cmpCaution: "差异较大：可能是大版本更新，也可能不是同一软件，请结合判定依据确认。",
        .cmpShowUnchanged: "显示未变化项", .cmpNoChanges: "两个版本在已检查的项目中没有差异",
        .cmpNoResults: "没有符合筛选条件的项目", .cmpUnreadableApp: "无法读取此应用的 Info.plist",
        .cmpHighlights: "重要变更", .cmpNoHighlights: "未发现重要变更，请参阅完整差异。",
        .cmpEffectiveMinimumOS: "推断的最低系统版本",
        .cmpCopyReport: "复制对比报告", .cmpCopyMarkdown: "复制 Markdown", .cmpUnverifiedCount: "未验证项",
        .largestFiles: "最大文件（最多 15 项）", .cmpSizeAttribution: "体积变化来源",
        .cmpByDirectory: "按顶层目录统计", .cmpLargestGrowth: "增长最多的文件（最多 10 项）",
        .cmpLargestReduction: "减少最多的文件（最多 10 项）",
        .signatureFailureDetails: "严格验签失败详情", .signatureResourceAdded: "未封签的新增资源",
        .signatureResourceAltered: "封签不匹配的资源", .signatureResourceMissing: "缺失的封签资源",
        .signatureResourceSideband: "附加数据无效的资源", .signatureResourceRecursive: "递归引用的资源",
        .signatureFailedComponent: "验签失败的组件",
        .componentDetails: "组件详情", .componentDependencyScope: "仅分析直接依赖。需要宿主加载上下文的路径可能无法验证。",
        .componentUnreadable: "无法读取组件。请重新扫描应用。", .componentLoading: "正在分析组件…",
        .compatibility: "兼容性检查", .compatibilityScope: "静态检查主程序的架构、最低系统要求与直接依赖。依赖路径基于本机；不测试启动、Rosetta 或插件。",
        .targetMacOS: "目标 macOS", .majorVersion: "主版本", .minorVersion: "次版本", .patchVersion: "补丁版本",
        .invalidTargetOS: "请输入有效的 macOS 版本。", .compatibilityNoSlice: "主程序没有该架构的切片。",
        .compatibilityTooOld: "目标 macOS 低于包内声明的要求", .compatibilityOtherPlatform: "此切片包含非 macOS 的构建声明，无法直接以该声明判断目标 macOS。",
        .compatibilityDependencyIssues: "直接必需依赖的问题", .compatibilityUnverifiedDeps: "未验证的必需依赖（含系统共享缓存候选）",
        .compatibilityOptionalDeps: "弱链接与延迟加载依赖",
        .rescanApp: "重新扫描", .inspectionFailed: "无法读取应用",
        .dropPairHint: "一次拖入两个 .app 可直接对比，进入后可交换顺序。",
        .saveSnapshot: "保存发布基线…", .savingSnapshot: "正在保存发布基线…", .openSnapshot: "打开基线…",
        .snapshotSaved: "已保存发布基线", .snapshotSaveFailed: "无法保存发布基线",
        .snapshotUnreadable: "基线无法读取或版本不受支持", .snapshotCaptured: "采集时间",
        .cmpBundleFiles: "包内文件差异", .cmpContentUnverified: "文件内容未验证",
        .cmpFilterPlaceholder: "筛选差异项…",
        .cmpIdentity: "基本信息", .cmpSize: "体积与构成", .cmpStructure: "结构变化",
        .cmpPlist: "Info.plist 差异", .cmpFileCount: "文件数", .cmpSandbox: "沙盒",
        .cmpForced: "已强制对比：两项可能不是同一软件，差异仅供参考。",
        .cmpEvidenceBundleID: "Bundle ID 相同", .cmpEvidenceTeam: "Team ID 相同",
        .cmpEvidenceCert: "签名证书相同", .cmpEvidenceName: "应用名称相同",
        .cmpEvidenceNameSimilar: "应用名称相近", .cmpEvidenceExec: "可执行文件名相同",
        .cmpEvidenceStructure: "内嵌结构高度重合",
        .cmpConcernBundleID: "Bundle ID 不同", .cmpConcernTeam: "Team ID 不同",
        .cmpConcernDistribution: "签名分发渠道不同",
        .cmpConcernName: "应用名称不同", .cmpConcernExec: "可执行文件名不同",
        .cmpConcernStructure: "内嵌结构差异较大",
        .cmpConcernSigning: "任一侧为 Ad-hoc 或未签名，缺少身份证据",
        .extName: "扩展名", .prioLogo: "优先级", .utis: "UTIs", .prioKey: "优先级",
        .iconFile: "图标文件", .noneDocType: "未声明自定义文档类型",
        .noneXattrs: "无任何扩展属性", .invalidApp: "不是 .app bundle",
        .fileMissing: "文件不存在", .analyzing: "正在分析 .app …",
        // RowView 通用
        .copyValue: "复制值", .copyKeyValue: "复制键值",
        // 基本信息
        .execPath: "可执行文件路径",
        // 架构
        .buildToolchain: "构建工具链",
        .noExecOrIntelSlice: "未找到可执行文件或无法解析 Intel 切片",
        .sliceSize: "切片大小", .offsetInFat: "在 Fat 中偏移", .nonFat: "—(非 Fat)",
        .machOMinOS: "Mach-O 最低系统 (minos)",
        .lsMinByArch: "按架构的最低系统版本",
        .plistHealth: "Info.plist 健康检查", .plistPath: "Info.plist 路径",
        .plistFormat: "格式", .missingKeys: "缺失的必需键",
        .invalidPlistKeys: "类型或值无效的键", .executableDeclared: "声明的文件有效",
        .executableCandidate: "仅找到候选可执行文件", .executableMissing: "未找到可执行文件",
        .executableExists: "主可执行文件存在", .codeSignatureResources: "签名资源 (_CodeSignature)",
        .healthOK: "正常", .healthIssues: "个问题",
        .warnMissingPlistKeys: "缺少系统读取应用所需的键，可能导致无法启动",
        .warnNoExecutable: "未找到主可执行文件",
        .dependencies: "依赖库 (Mach-O)", .depTotal: "依赖总数", .depSystem: "系统库",
        .depMissing: "缺失", .depWeak: "弱链接", .depArchMismatch: "架构不匹配",
        .depOk: "可解析", .depRPaths: "RPaths", .showAllDeps: "显示全部依赖",
        .warnDepsMissing: "有依赖无法解析，应用可能无法启动",
        .warnDepsArch: "部分依赖缺少主程序所需架构",
        .noDependencies: "无主可执行文件或依赖无法解析",
        // URL Scheme
        .noUrlScheme: "未声明 URL Scheme",
        // 隐私
        .noUsageDescription: "未声明任何 NS***UsageDescription 权限描述",
        // ATS
        .noATS: "未声明 NSAppTransportSecurity / ElectronAsarIntegrity",
        // Quarantine
        .rawValue: "原始值", .downloadAgent: "下载 Agent", .downloadUUID: "下载 UUID",
        .timestampHex: "时间戳(十六进制)", .downloadTime: "下载时间",
        .copyRemoveCmd: "复制移除命令", .pasteToRemoveHint: "在终端粘贴运行即可移除隔离标记",
        .noQuarantineHint: "未检测到 com.apple.quarantine 扩展属性 (可信来源 / 已清隔离)",
        // 代码签名
        .signState: "签名状态", .validity: "有效性", .strictValidation: "严格验证 (Strict)",
        .notarization: "公证 (Notarization)",
        .consistencyCheck: "一致性检查",
        .consistencyBundleID: "Bundle ID vs 签名 Identifier",
        .consistencyTeamID: "TeamIdentifier vs 签名 TeamID",
        .hardenedRuntime: "Hardened Runtime",
        .libraryValidation: "Library Validation",
        .match: "一致", .mismatch: "不一致",
        .warnBundleIDMismatch: "CFBundleIdentifier 与签名 Identifier 不一致 (可能被改包)",
        .warnTeamIDPlistMismatch: "Info.plist TeamIdentifier 与签名 TeamID 不一致",
        .warnNoHardenedRuntime: "未启用 Hardened Runtime",
        .warnNoLibraryValidation: "未启用 Library Validation",
        .copyCodesignCmd: "复制 codesign 命令", .copySpctlCmd: "复制 spctl 命令",
        .pasteToVerifyHint: "在终端粘贴运行即可手动验证签名 / 公证状态",
        .authorityChain: "Authority 链", .noEntitlements: "无 entitlements (未签名 / 无沙盒)",
        .certDetails: "证书详情", .certIssuer: "签发者", .certValidity: "有效期",
        .certFingerprint: "SHA-256 指纹", .certExpired: "已过期", .certExpiringSoon: "即将过期",
        .riskCount: "高风险 entitlements",
        .riskDisableLibraryValidation: "关闭库验证：可加载未签名/第三方 dylib",
        .riskUnsignedExecMemory: "允许未签名可执行内存（常见于 JIT / 注入）",
        .riskDyldEnv: "允许 DYLD_* 环境变量影响加载",
        .riskGetTaskAllow: "允许调试器附加 (get-task-allow，通常为 Debug 签名)",
        .riskDebugger: "允许以调试器身份运行 (cs.debugger)",
        .riskAllowJIT: "允许 JIT 可执行内存",
        .riskDisableExecPageProtection: "关闭可执行页保护 (危险)",
        .riskTempException: "使用临时例外 entitlement (通常仅限 App Store)",
        // 文件信息
        .fullPath: "完整路径", .totalSize: "总大小", .modifiedTime: "修改时间",
        .resolvedPath: "解析后路径", .systemLocation: "系统位置 (/System)",
        .systemLocationHint: "「系统位置」表示解析符号链接后位于 /System 只读系统卷；Apple 签名但不在 /System 的应用属于 Apple 分发工具，不一定预装。",
        .createdTime: "创建时间", .permissionsOctal: "权限 (octal)",
        // 子 bundle
        .versionLabel: "版本",
        .archShort: "架构",
        .warnSubInvalid: "签名验证未通过",
        .warnSubStrict: "严格验证未通过 (资源可能被修改)",
        .warnTeamMismatch: "Team ID 与主应用不一致",
        .warnArchMismatch: "架构少于主应用 (可能在部分 Mac 上无法加载)",
        // 空状态
        .noAppleScript: "未声明 AppleScript / Siri 相关支持",
        .noICloudContainer: "未声明 iCloud 容器", .noNotificationKeys: "未声明通知相关键",
        .noSwitches: "无相关开关", .noLocalizationKeys: "未声明帮助/本地化/Accent/Spotlight 关键词",
        .noIOSPortFields: "未声明 iOS 移植字段", .noBuildMetadata: "未声明 Electron/厂商/构建元数据",
        // 打开面板
        .pickAppPanelTitle: "选择 .app bundle",
        .bytesUnit: "字节",
        .noBonjour: "未声明 NSBonjourServices",
        .flagsRaw: "flags (原始)", .flagsDecoded: "flags (解码)",
        .emptyPlaceholder: "(无)",
        .unknownArch: "未知架构",
        .goArchSection: "跳转到「架构」分区",
        .goQuarantineSection: "跳转到「Quarantine」分区",
        .goCodeSignSection: "跳转到「代码签名」分区",
        .goEntitlementsSection: "跳转到「Entitlements」分区",
        .openInBrowser: "在浏览器中打开: ",
        .repository: "仓库", .license: "许可证",
        // 帮助页 - 分区标题
        .helpNotarizationTitle: "签名状态 / 公证状态",
        .helpSandboxTitle: "沙盒状态",
        .helpQuarantineTitle: "Quarantine 隔离标记",
        .helpValidityTitle: "签名有效性",
        .helpBadgesTitle: "其它标识",
        // 公证
        .helpNotarizedTitle: "已公证 (Notarized)",
        .helpNotarizedDesc: "严格签名验证不会确认 Apple 公证。即使检测到随包公证票据，SwiftLens 也不验证票据或执行 Gatekeeper 评估。",
        .helpDevIDTitle: "Developer ID 签名",
        .helpDevIDDesc: "签名使用 Developer ID Application 证书。签名有效性与公证状态分别展示。",
        .helpMASTitle: "Mac App Store",
        .helpMASDesc: "通过 Mac App Store 分发的应用（含第三方），使用 Apple Mac OS Application Signing 证书签名。",
        .helpIOSStoreTitle: "iOS App Store",
        .helpIOSStoreDesc: "iOS App Store 应用（含第三方），在 Apple Silicon Mac 上运行，使用 Apple iPhone OS Application Signing 证书签名。天然沙盒。",
        .helpAppleSystemTitle: "Apple 系统签名",
        .helpAppleSystemDesc: "由 Apple 的 macOS Software Signing 证书签名（系统自带应用或 Apple 分发的工具）。不要求公证；是否预装可结合「系统位置」判断。",
        .helpNotNotarizedTitle: "未公证",
        .helpNotNotarizedDesc: "用于 Ad-hoc、未签名、App Store 分发或 Apple 系统签名的代码。",
        .nUnverified: "公证未验证", .nNotApplicable: "公证不适用",
        .privacyDataLinked: "关联用户身份", .privacyDataPurposes: "收集用途",
        .depUnverified: "无法验证依赖", .dylibCurrentVersion: "动态库当前版本",
        .dylibCompatibilityVersion: "动态库兼容版本", .cpuSubtype: "CPU 子类型",
        .distribution: "签名分发渠道", .stapledTicket: "随包公证票据",
        .secureTimestamp: "可信签名时间戳", .designatedRequirement: "指定签名要求",
        .sandboxUnknown: "沙盒状态未知",
        // 沙盒
        .helpSandboxedTitle: "沙盒应用",
        .helpSandboxedDesc: "Entitlements 中含 com.apple.security.app-sandbox，应用运行在 App Sandbox 沙盒内，文件和网络访问受限。",
        .helpNoSandboxTitle: "非沙盒",
        .helpNoSandboxDesc: "未启用 App Sandbox。应用可自由访问系统资源（受用户权限限制）。",
        // 隔离
        .helpQuarantinedTitle: "已隔离",
        .helpQuarantinedDesc: "应用带 com.apple.quarantine 扩展属性，通常是从网络下载的。首次运行会触发 Gatekeeper 检查。",
        .helpNoQuarantineTitle: "无隔离",
        .helpNoQuarantineDesc: "未检测到 quarantine 标记。可能来自可信来源（如 App Store）或已手动清除。",
        // 签名有效性
        .helpBasicValidTitle: "基础有效 (Basic Valid)",
        .helpBasicValidDesc: "SecStaticCodeCheckValidity 基础验证通过 (kSecCSBasicValidateOnly)。仅校验签名结构完整, 不等同于 Gatekeeper 完整验证或资源封印验证。完整可信度请参考「签名状态/公证状态」徽章。",
        .helpInvalidTitle: "无效 (Invalid)",
        .helpInvalidDesc: "基础验证失败。签名可能被篡改或损坏。",
        .helpUntestedTitle: "未验证",
        .helpUntestedDesc: "未签名应用, 无法进行有效性验证。",
        .helpStrictValidTitle: "严格验证 (Strict)",
        .helpStrictValidDesc: "在基础验证之上额外校验资源封印 (CodeResources)、嵌套代码与所有架构切片；资源被篡改或缺失时会失败。",
        // 其它标识
        .helpAgentAppTitle: "Agent App (无 Dock)",
        .helpAgentAppDesc: "Info.plist 中 LSUIElement=true。无 Dock 图标、无主菜单栏，常用于后台工具或菜单栏应用。",
        .helpBackgroundTitle: "仅后台 (Background)",
        .helpBackgroundDesc: "Info.plist 中 LSBackgroundOnly=true。纯后台运行，无 UI。",
        .helpIOSPortTitle: "iOS 移植包",
        .helpIOSPortDesc: "Info.plist 中含 UI* 键（UIDeviceFamily / UILaunchStoryboardName 等），是 iOS 移植到 macOS 的应用。",
        // CLI / 复制摘要
        .cliPath: "路径", .cliVersion: "版本", .cliMinOS: "最低系统版本",
        .cliSDK: "SDK", .cliPlistKeys: "项", .cliArchs: "架构", .cliPlatforms: "支持平台",
        .cliCopyright: "版权", .cliUrlSchemes: "URL Schemes", .cliDocTypes: "文档类型",
        .cliSign: "签名", .cliSandbox: "沙盒", .cliSandboxYes: "是 (App Sandbox)", .cliSandboxNo: "否",
        .cliPrivacy: "隐私权限描述", .cliATS: "已声明 NSAppTransportSecurity", .cliElectron: "已声明 ElectronAsarIntegrity",
        .cliFormAgent: "形态: Agent App (无 Dock 图标)", .cliFormBackground: "形态: 仅后台运行 (LSBackgroundOnly)",
        .cliFormIOSPort: "形态: iOS 移植包 (含 UI* 键)",
        .cliSparkle: "Sparkle 自动更新", .cliAuthority: "Authority",
        .cliEntitlementsCount: "项", .cliEntitlementsNone: "无",
        .cliQuarantine: "时间", .cliQuarantineNone: "无",
        .cliXattrs: "扩展属性 (xattrs)", .cliSubBundles: "子 bundle",
        .cliMore: "另外", .cliFileSize: "文件大小", .cliFlagsDecoded: "flags(解码)", .cliFlagsRaw: "flags(原始)",
        .cliSignFlags: "签名 flags",         .cliDays: "天", .cliSeconds: "秒", .cliDownloadTime: "日期",
        .cliICloudContainers: "项",
        .discloseRawXml: "原始 XML",
        .disclosePlistAll: "展开 Info.plist 全部键值",
        .discloseCodesignDetail: "展开签名详情 (Security 框架合成)",
        .entryUnit: "项", .sandboxEnabled: "✅ 已启用 (com.apple.security.app-sandbox)",
        .sandboxDisabled: "❌ 未启用", .emptyDesc: "<空>",
        .atsNone: "无",         .dayUnit: "天", .secUnit: "秒",
        // SignedState
        .ssSigned: "已签名 (Signed)", .ssAdhoc: "Ad-hoc 签名", .ssUnsigned: "未签名 (Not signed)", .ssUnknown: "未知",
        // Validity
        .vValid: "基础有效 (Basic Valid)", .vInvalid: "无效 (Invalid)", .vUntested: "未验证",
        .strictPass: "通过", .strictFail: "未通过", .strictUntested: "—",
        // Notarization
        .nNotarized: "已公证 (Notarized)", .nDevID: "Developer ID 签名", .nMAS: "Mac App Store",
        .nIOSStore: "iOS App Store", .nAppleSystem: "Apple 系统签名", .nNotNotarized: "未公证",         .nUnknown: "未知",
        // 错误
        .errSecStaticCode: "SecStaticCodeCreateWithPath 失败",
        .errSecCodeCopySign: "SecCodeCopySigningInformation 失败",
        .unknownCert: "(未知证书)", .unsignedDetail: "(未签名)",
        .emptyPlaceholder2: "<空>", .unreadablePlaceholder: "<无法读取>",
        // Privacy 标题 (zh)
        .pContacts: "通讯录", .pCalendars: "日历", .pCalendarsFull: "日历完整访问",
        .pReminders: "提醒事项", .pRemindersFull: "提醒事项完整访问",
        .pLocation: "位置", .pLocationAlways: "位置 (始终)", .pLocationWhenInUse: "位置 (使用时)",
        .pLocationBoth: "位置 (始终+使用时)", .pLocationDefaultReduced: "位置精度 (降级)",
        .pCamera: "相机", .pMicrophone: "麦克风", .pAudioCapture: "音频捕获",
        .pBluetoothAlways: "蓝牙 (始终)", .pBluetoothPeripheral: "蓝牙外设",
        .pHealthShare: "健康共享", .pHealthClinical: "健康临床记录", .pHealthUpdate: "健康更新",
        .pHomeKit: "HomeKit", .pMotion: "运动与健身", .pExtension: "扩展 (Extensions)",
        .pAppleMusic: "Apple Music", .pPhotoLibrary: "照片库", .pPhotoLibraryAdd: "照片库 (添加)",
        .pCameraReaction: "相机反应手势", .pSpeechRecognition: "语音识别", .pSiri: "Siri",
        .pFilesDownloaded: "下载文件夹", .pAppleEvents: "Apple 事件 (自动化)",
        .pSystemAdministration: "系统管理 (特权)", .pVideoAccount: "视频订阅账号",
        .pCameraCapture: "相机捕获", .pFaceID: "Face ID", .pSystemExtension: "系统扩展",
        .pScreenCapture: "屏幕捕获", .pFileProvider: "文件提供者域", .pUserNotifications: "用户通知",
        .pLocalNotifications: "本地通知", .pRemoteNotifications: "远程通知",
        .pAutoFill: "自动填充 (验证码)", .pUpdateSecurityPolicy: "更新安全策略",
        .pLocationTemporary: "位置临时使用 (字典)", .pContactsAdd: "通讯录 (添加)",
        .pContactsCard: "联系人卡片", .pInputAssistant: "输入助手", .pDesktop: "桌面文件夹",
        .pDocuments: "文稿文件夹", .pDownloads: "下载文件夹", .pNetworkVolumes: "网络卷",
        .pRemovable: "可移动卷", .pServices: "服务 (Services)",
        .pAlways: " (始终)", .pWhenInUse: " (使用时)"
    ]

    /// 英文表（缺失时回退到 zh key 字面名）
    private static let en: [Key: String] = [
        .settings: "Settings", .about: "About SwiftLens", .help: "Help", .more: "More", .language: "Language", .theme: "Theme",
        .general: "General",
        .recentApps: "Recent Apps", .recentAppsEnabled: "Remember recent apps",
        .recentAppsHint: "Stored locally; security-scoped bookmarks keep read-only access after relaunch.",
        .removeRecent: "Remove Item", .clearRecentApps: "Clear Recent Apps",
        .recentValid: "Valid", .recentMissing: "Missing", .recentInvalid: "Invalid",
        .langSystem: "Follow System", .langZh: "中文", .langEn: "English",
        .themeSystem: "Follow System", .themeLight: "Light", .themeDark: "Dark",
        .close: "Close",
        .appName: "SwiftLens", .openApp: "Open .app", .clear: "Clear",
        .revealInFinder: "Reveal in Finder", .copySummary: "Copy Summary",
        .copyJSON: "Copy JSON", .copyEntitlementsXML: "Copy Entitlements XML",
        .search: "Search", .searchPlaceholder: "Search Info.plist, entitlements, sub-bundles, files, dependencies…",
        .searchResults: "Search Results", .noSearchResults: "No matches",
        .searchLimit: "Showing the first 300 results. Narrow your search to see more.", .jumpToSection: "Jump to Section",
        .placeholderOpen: "Drop .app here", .placeholderDrop: "Drop .app here",
        .placeholderRelease: "Release to load", .placeholderPick: "or click “Open .app” at top right",
        .badgeIsolated: "Quarantined", .badgeNoQuarantine: "No Quarantine",
        .badgeAgentApp: "Agent App (no Dock)", .badgeBackground: "Background-only",
        .badgeIOSPort: "iOS port",
        .badgeSandboxed: "Sandboxed", .badgeNoSandbox: "Not Sandboxed", .badgeStrictFail: "Strict validation failed",
        .basicInfo: "Basic",
        .iconTitle: "App Icon",
        .iconSource: "Source", .iconFileLabel: "File", .iconFileSizeLabel: "File Size",
        .iconMaxSizeLabel: "Largest", .iconAlphaLabel: "Alpha", .iconColorSpaceLabel: "Color Space",
        .iconAlphaYes: "Present", .iconAlphaNo: "None", .iconAlphaUnknown: "Unknown",
        .iconKindICNS: "ICNS file", .iconKindPNG: "PNG image", .iconKindJPEG: "JPEG image",
        .iconKindTIFF: "TIFF image", .iconKindGIF: "GIF image",
        .iconKindAssetCatalog: "Assets.car catalog", .iconKindSystem: "System-rendered icon",
        .iconKindUnknown: "Unknown format",
        .iconDeclaredLabel: "Info.plist Declarations", .iconDeclaredFileMissing: "Declared icon file not found",
        .iconStandardSizes: "Icon Resource Sizes",
        .iconStandardNote: "Icon resources usually cover @1x/@2x versions for 16–512 pt.",
        .iconRecommendedSummary: "Recommended macOS icon (classic .icns grid): 1024 × 1024 px canvas · 824 × 824 px body · 100 px transparent margins · 185.4 px continuous corner radius.",
        .iconSizePresentHelp: "This pixel size exists in the icon resource",
        .iconSizeMissingHelp: "This pixel size is missing from the icon resource",
        .iconSizeUnknownHelp: "Individual sizes cannot be enumerated; only the system-rendered icon is available",
        .iconSizeUnknown: "Unavailable",
        .iconResources: "Icon Resources", .iconNoResources: "No enumerable icon size resources were found.",
        .iconAssetCatalogNote: "The icon is compiled into Assets.car, so individual sizes cannot be enumerated; the status above reflects the system-rendered icon.",
        .iconAssetCatalogMixedNote: "This app also ships an Assets.car; sizes missing from the ICNS may come from the asset catalog and cannot be enumerated directly.",
        .iconFallbackNote: "No standalone icon file was found; this is the system-rendered icon and its original sizes are unknown.",
        .iconPreviewHelp: "Click to reveal the icon file in Finder",
        .iconPreviewTitle: "Size Preview",
        .iconPreviewHint: "Click to preview the icon at this size",
        .iconPreviewSourceLabel: "Source", .iconPreviewTargetLabel: "Canvas",
        .iconPreviewBodyLabel: "Icon body",
        .iconPreviewNoSource: "No source resource",
        .iconPreviewExact: "The resource matches the canvas size exactly.",
        .iconPreviewUpscaled: "The resource is smaller than the canvas size; the preview is upscaled.",
        .iconPreviewDownscaled: "The resource is larger than the canvas size; the preview is downscaled.",
        .iconPreviewUnknown: "Original sizes cannot be confirmed; the preview is for reference only.",
        .iconPreviewDashedNote: "The dashed rounded box marks Apple's recommended icon body (824 / 1024).",
        .runtime: "Runtime & Deployment",
        .architectures: "Architectures (Mach-O)", .documentTypes: "Document Types (CFBundleDocumentTypes)",
        .urlSchemes: "URL Schemes", .privacy: "Privacy (TCC Usage Descriptions)",
        .privacyManifests: "Privacy Manifests (PrivacyInfo.xcprivacy)",
        .privacyTracking: "Tracking", .privacyAccessedAPIs: "Accessed APIs",
        .privacyReasons: "Reasons", .privacyCollectedData: "Collected Data Types",
        .privacyTrackingDomains: "Tracking Domains", .noPrivacyManifest: "No PrivacyInfo.xcprivacy found",
        .masReceipt: "App Store Receipt",
        .ats: "Network Security / ATS · Electron", .quarantine: "Quarantine Flag",
        .xattrs: "Extended Attributes (xattrs)", .codeSigning: "Code Signing",
        .entitlements: "Entitlements", .subBundles: "Embedded Sub Bundles",
        .launchAgents: "Launch Agents / Daemons",
        .sparkle: "Sparkle Auto Update", .appleScriptSiri: "AppleScript / Siri / Intents",
        .icloud: "iCloud (NSUbiquitousContainers)", .notifications: "Notifications",
        .behaviors: "Misc Switches (Lifecycle / Crypto / GPU)",
        .localization: "Help / Localization / Accent / Spotlight",
        .iosPortFields: "iOS port fields (UI* keys)", .buildMetadata: "Electron / Build metadata / Vendor",
        .bonjour: "Bonjour (NSBonjourServices)",
        .fileInfo: "File Info", .rawPlist: "Info.plist (raw)", .rawCodesign: "codesign (raw)",
        .sizeBreakdown: "Size Breakdown",
        // 文件树 / 经典结构
        .bundleTree: "File Tree",
        .treeOmitted: "More items not expanded",
        .treeTruncated: "Very large bundle: only some items are listed; sizes are still complete.",
        .bundleScanIncomplete: "Some files or directories could not be read. Sizes, file counts, and differences may be incomplete.",
        .treeCopyPath: "Copy relative path",
        .treeExpandCommon: "Expand common", .treeExpandAll: "Expand all",
        .treeCollapseAll: "Collapse all", .treeFileUnit: "files",
        .treemapTitle: "Size Treemap",
        .treeModeTreemap: "Treemap only", .treeModeTree: "File tree only", .treeModeBoth: "Treemap + file tree",
        .treeModeHint: "Choose how to show the file tree and treemap",
        .treemapHint: "Area is proportional to size. Hover to inspect; click to reveal in Finder.",
        .treemapColorHint: "Colors follow structure: macOS/executables are blue, Resources orange, PlugIns/XPC/Helpers green, Frameworks purple, signature files teal. Other branches get a stable color from their path without repeating at the same level; children inherit the branch hue and get lighter with depth.",
        .treemapNoData: "No size data is available to draw the treemap.",
        .showFileTree: "Show file tree", .hideFileTree: "Hide file tree",
        .twoColumnReport: "Two-column view",
        .showFileTreeHint: "When off, the file tree is hidden from the main panel; re-enable it here or from the More menu.",
        .helpTabBadges: "Badges", .helpTabStructure: "Bundle Structure",
        .helpStructureIntro: "Standard composition of a macOS .app. Annotated items in the file tree map to these entries, and the important explanations also appear inline in the tree.",
        .structureGroupContainer: "Container & Code", .structureGroupSignature: "Signature & Metadata",
        .structureGroupResources: "Resources & Privacy",
        .roleBundleRoot: "App bundle", .roleBundleRootDesc: "Bundle root; macOS reads Contents/ and the top-level signature data from here.",
        .roleContents: "Standard container", .roleContentsDesc: "Standard macOS layout: Info.plist, the executable, resources and embedded code live here.",
        .roleMacOS: "Executables", .roleMacOSDesc: "Holds the main executable named by CFBundleExecutable plus helper binaries.",
        .roleExecutable: "Main executable", .roleExecutableDesc: "The Mach-O binary named by CFBundleExecutable; this is what actually runs at launch.",
        .roleResources: "Resources", .roleResourcesDesc: "Images, sounds, strings, nibs, icons, asset catalogs and other runtime data.",
        .roleFrameworks: "Embedded frameworks", .roleFrameworksDesc: "Private frameworks and dylibs shipped with the app; each usually carries its own signature.",
        .roleSharedFrameworks: "Shared frameworks", .roleSharedFrameworksDesc: "Frameworks shared by the main app and its embedded XPC services or plug-ins.",
        .rolePlugIns: "Plug-ins", .rolePlugInsDesc: "Loadable plug-ins: extensions, Quick Look generators, preference panes and more.",
        .roleXPCServices: "XPC services", .roleXPCServicesDesc: "Helper services launched on demand to isolate work or cross privilege boundaries.",
        .roleHelpers: "Helpers", .roleHelpersDesc: "Helper apps or command-line tools launched by the main app.",
        .roleLibrary: "Library", .roleLibraryDesc: "App-specific support files: LaunchAgents, login items, scripts, provisioning profiles.",
        .roleCodeSignature: "Signature resources", .roleCodeSignatureDesc: "Bundle-relative signature: the resource seal plus per-file rules.",
        .roleCodeResources: "Resource seal", .roleCodeResourcesDesc: "CodeResources lists hashes and signing rules for every sealed file.",
        .roleInfoPlist: "App metadata", .roleInfoPlistDesc: "Declares identity, version, executable name and document types; read first at launch.",
        .rolePkgInfo: "Legacy package info", .rolePkgInfoDesc: "Old 8-byte marker: 4-byte package type (APPL) plus a 4-byte creator code (often ????).",
        .roleEmbeddedProfile: "Provisioning profile", .roleEmbeddedProfileDesc: "Embedded profile for Developer ID / App Store distribution with entitlements and certificates.",
        .rolePrivacyManifest: "Privacy manifest", .rolePrivacyManifestDesc: "Declares collected data, tracking and Required Reason APIs.",
        .roleLocalization: "Localized resources", .roleLocalizationDesc: "A *.lproj folder holds one language's strings, nibs and .stringsdict files.",
        .roleAssetCatalog: "Compiled asset catalog", .roleAssetCatalogDesc: "Assets.car: compiled images, colors, symbols and the app icon.",
        .roleIcon: "Icon", .roleIconDesc: "The .icns icon referenced by CFBundleIconFile / CFBundleIconName.",
        .roleReceipt: "App Store receipt", .roleReceiptDesc: "_MASReceipt/receipt proves the app came from the Mac App Store.",
        .roleWrapper: "iOS wrapper", .roleWrapperDesc: "Wrapper/<name>.app is the iPhone / iPad bundle layout, runnable on Apple silicon.",
        // 版本对比
        .compareVersions: "Compare Versions…", .compareWindowTitle: "Compare Versions",
        .cmpOldVersion: "Older version", .cmpNewVersion: "Newer version",
        .cmpPickApp: "Choose .app", .cmpChange: "Change",
        .cmpDropHint: "Drop an .app, or click to choose",
        .cmpReadyHint: "Pick two versions of an .app to compare. A changed bundle ID or app name can still be matched.",
        .cmpAnalyzing: "Analyzing both versions…",
        .cmpSwap: "Swap versions",
        .cmpIdentitySame: "Same software confirmed", .cmpIdentityLikely: "Likely the same software",
        .cmpIdentityUncertain: "Cannot confirm the same software",
        .cmpIdentityHint: "Signing identity, executable name, app name and embedded structure are used as evidence. If you are sure, compare anyway.",
        .cmpForceCompare: "Compare anyway",
        .cmpEvidence: "Evidence", .cmpConcerns: "Concerns", .cmpSimilarity: "Similarity",
        .cmpChangedUnit: "changed", .cmpDifferences: "Differences", .cmpSizeDelta: "Size change",
        .cmpCaution: "Large differences: could be a major update, or a different app. Check the evidence before trusting the result.",
        .cmpShowUnchanged: "Show unchanged", .cmpNoChanges: "No differences in the checked items",
        .cmpNoResults: "No items match the filter", .cmpUnreadableApp: "Could not read this app’s Info.plist",
        .cmpHighlights: "Key changes", .cmpNoHighlights: "No key changes found. See the full comparison.",
        .cmpEffectiveMinimumOS: "Inferred minimum OS",
        .cmpCopyReport: "Copy comparison report", .cmpCopyMarkdown: "Copy Markdown", .cmpUnverifiedCount: "Unverified items",
        .largestFiles: "Largest files (up to 15)", .cmpSizeAttribution: "Where the size changed",
        .cmpByDirectory: "By top-level directory", .cmpLargestGrowth: "Largest file increases (up to 10)",
        .cmpLargestReduction: "Largest file decreases (up to 10)",
        .signatureFailureDetails: "Strict validation failure details", .signatureResourceAdded: "Added unsealed resource",
        .signatureResourceAltered: "Modified sealed resource", .signatureResourceMissing: "Missing sealed resource",
        .signatureResourceSideband: "Resource with invalid sideband data", .signatureResourceRecursive: "Recursively referenced resource",
        .signatureFailedComponent: "Component that failed validation",
        .componentDetails: "Component Details", .componentDependencyScope: "Direct dependencies only. Paths that depend on the host’s load context may be unverified.",
        .componentUnreadable: "Could not read the component. Rescan the app.", .componentLoading: "Analyzing component…",
        .compatibility: "Compatibility Check", .compatibilityScope: "Statically checks the main executable’s architecture, minimum OS and direct dependencies. Paths reflect this Mac; launch, Rosetta and plug-ins are not tested.",
        .targetMacOS: "Target macOS", .majorVersion: "Major version", .minorVersion: "Minor version", .patchVersion: "Patch version",
        .invalidTargetOS: "Enter a valid macOS version.", .compatibilityNoSlice: "The main executable has no slice for this architecture.",
        .compatibilityTooOld: "Target macOS is below a declared requirement", .compatibilityOtherPlatform: "This slice declares a non-macOS platform. Its minimum OS cannot be compared directly with the target macOS.",
        .compatibilityDependencyIssues: "Required direct dependency issues", .compatibilityUnverifiedDeps: "Unverified required dependencies (including system shared-cache candidates)",
        .compatibilityOptionalDeps: "Weak-linked and lazy-loaded dependencies",
        .rescanApp: "Rescan", .inspectionFailed: "Could Not Read App",
        .dropPairHint: "Drop two .app bundles to compare them. You can swap their order in the comparison window.",
        .saveSnapshot: "Save Release Baseline…", .savingSnapshot: "Saving release baseline…", .openSnapshot: "Open Baseline…",
        .snapshotSaved: "Release Baseline Saved", .snapshotSaveFailed: "Could Not Save Release Baseline",
        .snapshotUnreadable: "Could not read the baseline or its format version is unsupported", .snapshotCaptured: "Captured",
        .cmpBundleFiles: "Bundle file differences", .cmpContentUnverified: "File contents unverified",
        .cmpFilterPlaceholder: "Filter differences…",
        .cmpIdentity: "Identity & basics", .cmpSize: "Size & composition", .cmpStructure: "Structure changes",
        .cmpPlist: "Info.plist diff", .cmpFileCount: "Files", .cmpSandbox: "Sandbox",
        .cmpForced: "Forced comparison: these may not be the same software; treat the differences as reference only.",
        .cmpEvidenceBundleID: "Same bundle ID", .cmpEvidenceTeam: "Same Team ID",
        .cmpEvidenceCert: "Same signing certificate", .cmpEvidenceName: "Same app name",
        .cmpEvidenceNameSimilar: "Similar app name", .cmpEvidenceExec: "Same executable name",
        .cmpEvidenceStructure: "Embedded structure largely matches",
        .cmpConcernBundleID: "Different bundle ID", .cmpConcernTeam: "Different Team ID",
        .cmpConcernDistribution: "Different signing distribution channels",
        .cmpConcernName: "Different app name", .cmpConcernExec: "Different executable name",
        .cmpConcernStructure: "Embedded structure differs substantially",
        .cmpConcernSigning: "At least one side is ad-hoc or unsigned; identity evidence is weak",
        .extName: "Extensions", .prioLogo: "Rank", .utis: "UTIs", .prioKey: "Rank",
        .iconFile: "Icon file", .noneDocType: "No custom document type declared",
        .noneXattrs: "No extended attributes", .invalidApp: "Not an .app bundle",
        .fileMissing: "File not found", .analyzing: "Analyzing .app …",
        // RowView 通用
        .copyValue: "Copy Value", .copyKeyValue: "Copy Key:Value",
        // 基本信息
        .execPath: "Executable Path",
        // 架构
        .buildToolchain: "Build Toolchain",
        .noExecOrIntelSlice: "No executable found, or Intel slice could not be parsed",
        .sliceSize: "Slice Size", .offsetInFat: "Offset in Fat", .nonFat: "— (not fat)",
        .machOMinOS: "Mach-O minos",
        .lsMinByArch: "Min OS by Architecture",
        .plistHealth: "Info.plist Health", .plistPath: "Info.plist path",
        .plistFormat: "Format", .missingKeys: "Missing required keys",
        .invalidPlistKeys: "Keys with invalid types or values", .executableDeclared: "Declared executable found",
        .executableCandidate: "Only a candidate executable found", .executableMissing: "Executable not found",
        .executableExists: "Executable exists", .codeSignatureResources: "Signature resources (_CodeSignature)",
        .healthOK: "OK", .healthIssues: "issues",
        .warnMissingPlistKeys: "Missing keys required by the system to launch the app",
        .warnNoExecutable: "Main executable not found",
        .dependencies: "Dependencies (Mach-O)", .depTotal: "Total", .depSystem: "System",
        .depMissing: "Missing", .depWeak: "Weak", .depArchMismatch: "Arch mismatch",
        .depOk: "Resolved", .depRPaths: "RPaths", .showAllDeps: "Show all dependencies",
        .warnDepsMissing: "Some dependencies cannot be resolved; the app may fail to launch",
        .warnDepsArch: "Some dependencies lack architectures required by the app",
        .noDependencies: "No main executable, or dependencies could not be parsed",
        // URL Scheme
        .noUrlScheme: "No URL Scheme declared",
        // 隐私
        .noUsageDescription: "No NS***UsageDescription declared",
        // ATS
        .noATS: "No NSAppTransportSecurity / ElectronAsarIntegrity declared",
        // Quarantine
        .rawValue: "Raw", .downloadAgent: "Download Agent", .downloadUUID: "Download UUID",
        .timestampHex: "Timestamp (hex)", .downloadTime: "Download Time",
        .copyRemoveCmd: "Copy Remove Command", .pasteToRemoveHint: "Paste in Terminal to remove quarantine flag",
        .noQuarantineHint: "No com.apple.quarantine attribute (trusted source / already cleared)",
        // 代码签名
        .signState: "Signature State", .validity: "Validity", .strictValidation: "Strict Validation",
        .notarization: "Notarization",
        .consistencyCheck: "Consistency Checks",
        .consistencyBundleID: "Bundle ID vs Signature Identifier",
        .consistencyTeamID: "TeamIdentifier vs Signature TeamID",
        .hardenedRuntime: "Hardened Runtime",
        .libraryValidation: "Library Validation",
        .match: "Match", .mismatch: "Mismatch",
        .warnBundleIDMismatch: "CFBundleIdentifier differs from the signature Identifier (possible repackaging)",
        .warnTeamIDPlistMismatch: "Info.plist TeamIdentifier differs from the signature TeamID",
        .warnNoHardenedRuntime: "Hardened Runtime is not enabled",
        .warnNoLibraryValidation: "Library Validation is not enabled",
        .copyCodesignCmd: "Copy codesign Command", .copySpctlCmd: "Copy spctl Command",
        .pasteToVerifyHint: "Paste in Terminal to manually verify signature / notarization",
        .authorityChain: "Authority Chain", .noEntitlements: "No entitlements (unsigned / no sandbox)",
        .certDetails: "Certificate Details", .certIssuer: "Issuer", .certValidity: "Validity",
        .certFingerprint: "SHA-256 Fingerprint", .certExpired: "Expired", .certExpiringSoon: "Expiring soon",
        .riskCount: "High-risk entitlements",
        .riskDisableLibraryValidation: "Library validation disabled: unsigned/third-party dylibs may load",
        .riskUnsignedExecMemory: "Unsigned executable memory allowed (JIT / injection)",
        .riskDyldEnv: "DYLD_* environment variables can affect loading",
        .riskGetTaskAllow: "Debugger attach allowed (get-task-allow, usually debug signing)",
        .riskDebugger: "Runs with debugger entitlement (cs.debugger)",
        .riskAllowJIT: "JIT executable memory allowed",
        .riskDisableExecPageProtection: "Executable page protection disabled (dangerous)",
        .riskTempException: "Uses temporary-exception entitlement (normally App Store only)",
        // 文件信息
        .fullPath: "Full Path", .totalSize: "Total Size", .modifiedTime: "Modification Time",
        .resolvedPath: "Resolved Path", .systemLocation: "System location (/System)",
        .systemLocationHint: "System location means the resolved path is on the read-only /System volume. An Apple-signed app outside /System is Apple-distributed but not necessarily preinstalled.",
        .createdTime: "Creation Time", .permissionsOctal: "Permissions (octal)",
        // 子 bundle
        .versionLabel: "Version",
        .archShort: "Architectures",
        .warnSubInvalid: "Signature validation failed",
        .warnSubStrict: "Strict validation failed (resources may be modified)",
        .warnTeamMismatch: "Team ID differs from the main app",
        .warnArchMismatch: "Fewer architectures than the main app (may fail on some Macs)",
        // 空状态
        .noAppleScript: "No AppleScript / Siri support declared",
        .noICloudContainer: "No iCloud container declared", .noNotificationKeys: "No notification keys declared",
        .noSwitches: "No switches declared", .noLocalizationKeys: "No Help/i10n/Accent/Spotlight keywords declared",
        .noIOSPortFields: "No iOS port fields declared", .noBuildMetadata: "No Electron / vendor / build metadata declared",
        // 打开面板
        .pickAppPanelTitle: "Select .app bundle",
        .bytesUnit: "bytes",
        .noBonjour: "No NSBonjourServices declared",
        .flagsRaw: "flags (raw)", .flagsDecoded: "flags (decoded)",
        .emptyPlaceholder: "(empty)",
        .unknownArch: "Unknown arch",
        .goArchSection: "Go to Architecture section",
        .goQuarantineSection: "Go to Quarantine section",
        .goCodeSignSection: "Go to Code Signing section",
        .goEntitlementsSection: "Go to Entitlements section",
        .openInBrowser: "Open in browser: ",
        .repository: "Repository", .license: "License",
        // 帮助页 - 分区标题
        .helpNotarizationTitle: "Signature / Notarization State",
        .helpSandboxTitle: "Sandbox State",
        .helpQuarantineTitle: "Quarantine Flag",
        .helpValidityTitle: "Signature Validity",
        .helpBadgesTitle: "Other Badges",
        // 公证
        .helpNotarizedTitle: "Notarized",
        .helpNotarizedDesc: "Strict signature validation does not establish Apple notarization. SwiftLens detects stapled tickets without verifying them or performing Gatekeeper assessment.",
        .helpDevIDTitle: "Developer ID",
        .helpDevIDDesc: "Signed with a Developer ID Application certificate. Signature validity and notarization are shown separately.",
        .helpMASTitle: "Mac App Store",
        .helpMASDesc: "Distributed via the Mac App Store (including third-party apps), signed with the Apple Mac OS Application Signing certificate.",
        .helpIOSStoreTitle: "iOS App Store",
        .helpIOSStoreDesc: "iOS App Store app (including third-party) running on Apple Silicon Mac, signed with the Apple iPhone OS Application Signing certificate. Inherently sandboxed.",
        .helpAppleSystemTitle: "Apple System Signed",
        .helpAppleSystemDesc: "Signed with Apple's macOS Software Signing certificate (preinstalled system apps or Apple-distributed tools). Notarization is not required; use System location to tell whether it is preinstalled.",
        .helpNotNotarizedTitle: "Not Notarized",
        .helpNotNotarizedDesc: "Used for ad-hoc, unsigned, App Store, or Apple system-signed code.",
        .nUnverified: "Notarization unverified", .nNotApplicable: "Notarization not applicable",
        .privacyDataLinked: "Linked to identity", .privacyDataPurposes: "Collection purposes",
        .depUnverified: "Dependency unverified", .dylibCurrentVersion: "Dylib current version",
        .dylibCompatibilityVersion: "Dylib compatibility version", .cpuSubtype: "CPU subtype",
        .distribution: "Signing distribution", .stapledTicket: "Stapled notarization ticket",
        .secureTimestamp: "Secure signing timestamp", .designatedRequirement: "Designated requirement",
        .sandboxUnknown: "Sandbox status unknown",
        // 沙盒
        .helpSandboxedTitle: "Sandboxed",
        .helpSandboxedDesc: "Entitlements include com.apple.security.app-sandbox; the app runs inside App Sandbox with restricted file and network access.",
        .helpNoSandboxTitle: "Not Sandboxed",
        .helpNoSandboxDesc: "App Sandbox is not enabled. The app can freely access system resources (subject to user permissions).",
        // 隔离
        .helpQuarantinedTitle: "Quarantined",
        .helpQuarantinedDesc: "The app carries the com.apple.quarantine extended attribute, typically from a download. First launch triggers a Gatekeeper check.",
        .helpNoQuarantineTitle: "No Quarantine",
        .helpNoQuarantineDesc: "No quarantine flag detected. May come from a trusted source (e.g. App Store) or have been manually cleared.",
        // 签名有效性
        .helpBasicValidTitle: "Basic Valid",
        .helpBasicValidDesc: "SecStaticCodeCheckValidity basic validation passed (kSecCSBasicValidateOnly). Only verifies signature structure; not equivalent to full Gatekeeper or sealed-resource validation. See the Signature/Notarization badge for trustworthiness.",
        .helpInvalidTitle: "Invalid",
        .helpInvalidDesc: "Basic validation failed. The signature may be tampered or corrupted.",
        .helpUntestedTitle: "Untested",
        .helpUntestedDesc: "The app is unsigned; validity could not be checked.",
        .helpStrictValidTitle: "Strict Validation",
        .helpStrictValidDesc: "In addition to basic validation, verifies the sealed resources (CodeResources), nested code, and every architecture slice; fails if resources were modified or are missing.",
        // 其它标识
        .helpAgentAppTitle: "Agent App (no Dock)",
        .helpAgentAppDesc: "Info.plist has LSUIElement=true. No Dock icon and no main menu bar; commonly used for background tools or menu-bar apps.",
        .helpBackgroundTitle: "Background-only",
        .helpBackgroundDesc: "Info.plist has LSBackgroundOnly=true. Runs purely in the background with no UI.",
        .helpIOSPortTitle: "iOS port",
        .helpIOSPortDesc: "Info.plist contains UI* keys (UIDeviceFamily / UILaunchStoryboardName, etc.); an iOS app ported to macOS.",
        // CLI / 复制摘要
        .cliPath: "Path", .cliVersion: "Version", .cliMinOS: "Min OS Version",
        .cliSDK: "SDK", .cliPlistKeys: "keys", .cliArchs: "Architectures", .cliPlatforms: "Supported Platforms",
        .cliCopyright: "Copyright", .cliUrlSchemes: "URL Schemes", .cliDocTypes: "Document Types",
        .cliSign: "Signature", .cliSandbox: "Sandbox", .cliSandboxYes: "Yes (App Sandbox)", .cliSandboxNo: "No",
        .cliPrivacy: "Privacy Usage Descriptions", .cliATS: "Declared NSAppTransportSecurity", .cliElectron: "Declared ElectronAsarIntegrity",
        .cliFormAgent: "Form: Agent App (no Dock icon)", .cliFormBackground: "Form: Background-only (LSBackgroundOnly)",
        .cliFormIOSPort: "Form: iOS port (contains UI* keys)",
        .cliSparkle: "Sparkle Auto Update", .cliAuthority: "Authority",
        .cliEntitlementsCount: "entries", .cliEntitlementsNone: "none",
        .cliQuarantine: "Time", .cliQuarantineNone: "none",
        .cliXattrs: "Extended Attributes (xattrs)", .cliSubBundles: "Sub Bundles",
        .cliMore: "more", .cliFileSize: "File Size", .cliFlagsDecoded: "flags (decoded)", .cliFlagsRaw: "flags (raw)",
        .cliSignFlags: "Signature flags",         .cliDays: "days", .cliSeconds: "seconds", .cliDownloadTime: "Date",
        .cliICloudContainers: "entries",
        .discloseRawXml: "Raw XML",
        .disclosePlistAll: "Expand all Info.plist keys",
        .discloseCodesignDetail: "Expand signing details (synthesized from Security framework)",
        .entryUnit: "entries",
        .sandboxEnabled: "✅ Enabled (com.apple.security.app-sandbox)",
        .sandboxDisabled: "❌ Disabled",
        .emptyDesc: "<empty>",
        .atsNone: "None",         .dayUnit: "days", .secUnit: "seconds",
        // SignedState
        .ssSigned: "Signed", .ssAdhoc: "Ad-hoc signed", .ssUnsigned: "Not signed", .ssUnknown: "Unknown",
        // Validity
        .vValid: "Basic Valid", .vInvalid: "Invalid", .vUntested: "Untested",
        .strictPass: "Pass", .strictFail: "Fail", .strictUntested: "—",
        // Notarization
        .nNotarized: "Notarized", .nDevID: "Developer ID", .nMAS: "Mac App Store",
        .nIOSStore: "iOS App Store", .nAppleSystem: "Apple System Signed", .nNotNotarized: "Not Notarized",         .nUnknown: "Unknown",
        // 错误
        .errSecStaticCode: "SecStaticCodeCreateWithPath failed",
        .errSecCodeCopySign: "SecCodeCopySigningInformation failed",
        .unknownCert: "(unknown certificate)", .unsignedDetail: "(unsigned)",
        .emptyPlaceholder2: "<empty>", .unreadablePlaceholder: "<unreadable>",
        // Privacy 标题 (en)
        .pContacts: "Contacts", .pCalendars: "Calendars", .pCalendarsFull: "Calendars (full)",
        .pReminders: "Reminders", .pRemindersFull: "Reminders (full)",
        .pLocation: "Location", .pLocationAlways: "Location (always)", .pLocationWhenInUse: "Location (when in use)",
        .pLocationBoth: "Location (always + when in use)", .pLocationDefaultReduced: "Location accuracy (reduced)",
        .pCamera: "Camera", .pMicrophone: "Microphone", .pAudioCapture: "Audio Capture",
        .pBluetoothAlways: "Bluetooth (always)", .pBluetoothPeripheral: "Bluetooth Peripheral",
        .pHealthShare: "Health Share", .pHealthClinical: "Health Clinical Records", .pHealthUpdate: "Health Update",
        .pHomeKit: "HomeKit", .pMotion: "Motion & Fitness", .pExtension: "Extensions",
        .pAppleMusic: "Apple Music", .pPhotoLibrary: "Photo Library", .pPhotoLibraryAdd: "Photo Library (add)",
        .pCameraReaction: "Camera Reaction Gestures", .pSpeechRecognition: "Speech Recognition", .pSiri: "Siri",
        .pFilesDownloaded: "Downloads Folder", .pAppleEvents: "Apple Events (automation)",
        .pSystemAdministration: "System Administration (privileged)", .pVideoAccount: "Video Subscriber Account",
        .pCameraCapture: "Camera Capture", .pFaceID: "Face ID", .pSystemExtension: "System Extension",
        .pScreenCapture: "Screen Capture", .pFileProvider: "File Provider Domain", .pUserNotifications: "User Notifications",
        .pLocalNotifications: "Local Notifications", .pRemoteNotifications: "Remote Notifications",
        .pAutoFill: "AutoFill (one-time code)", .pUpdateSecurityPolicy: "Update Security Policy",
        .pLocationTemporary: "Location Temporary Use (dictionary)", .pContactsAdd: "Contacts (add)",
        .pContactsCard: "Contact Card", .pInputAssistant: "Input Assistant", .pDesktop: "Desktop Folder",
        .pDocuments: "Documents Folder", .pDownloads: "Downloads Folder", .pNetworkVolumes: "Network Volumes",
        .pRemovable: "Removable Volumes", .pServices: "Services",
        .pAlways: " (always)", .pWhenInUse: " (when in use)"
    ]

    /// 当前生效语言（system 时按系统首选判断）。
    private static var current: AppLanguage {
        let raw = UserDefaults.standard.string(forKey: "swiftlens.language") ?? AppLanguage.system.rawValue
        let lang = AppLanguage(rawValue: raw) ?? .system
        switch lang {
        case .zh: return .zh
        case .en: return .en
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            return preferred.hasPrefix("zh") ? .zh : .en
        }
    }

    /// 查询字符串。注意：因为不依赖 SwiftUI 环境，调用者需要让视图依赖 AppState.language 以便刷新。
    static func t(_ key: Key) -> String {
        switch current {
        case .zh, .system: return zh[key] ?? key.rawValue
        case .en:          return en[key] ?? zh[key] ?? key.rawValue
        }
    }
}
