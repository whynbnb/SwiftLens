<p align="center">
  <img src="docs/appicon.png" width="140" alt="SwiftLens 图标">
</p>

<h1 align="center">SwiftLens</h1>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2015.0%2B-blue" alt="平台: macOS 15+">
  <img src="https://img.shields.io/badge/Swift-6.0-orange" alt="Swift 6">
  <img src="https://img.shields.io/badge/UI-SwiftUI-purple" alt="SwiftUI">
  <img src="https://img.shields.io/badge/SPM-compatible-brightgreen" alt="Swift Package Manager">
  <img src="https://img.shields.io/badge/App%20Sandbox-enabled-brightgreen" alt="App Sandbox">
  <img src="https://img.shields.io/badge/license-MIT-green" alt="许可: MIT">
</p>

> Vibe Coding而成（DeepSeek V4.1 Flash / OpenCode）

一个用 Swift / SwiftUI / SPM 编写的原生 macOS `.app` 信息查看器。把任意 `.app` 拖到窗口里，SwiftLens 会在一个可滚动的报告中一次性展开它的身份、签名、隔离状态、架构、entitlements、内嵌子 bundle 以及数十个其它 Info.plist 字段。

**SwiftLens 运行在 App Sandbox 沙盒中**：只读检查用户选中的应用包，不调用 `codesign` / `spctl` 等子进程，也不修改被检查的应用包。签名信息和隔离标记通过 Apple 的 Security framework 与 `getxattr` 读取。移除隔离的命令可复制到剪贴板；发布基线保存在 SwiftLens 自己的 Application Support 目录中。

> English version: [README.md](./README.md).

![SwiftLens 预览（中文）](docs/preview-cn.png)

## 功能

- **报告布局与导航** —— 「更多 ▸ 两列视图」可在主窗口切换单列与两列，并记住选择。报告顶部可「跳到分区」；「更多 ▸ 重新扫描」（`⌘R`）可刷新当前应用包。
- **版本检查** —— 对比窗口汇总签名、权限声明、最低系统要求、隐私、组件与启动项的变化，支持复制 Markdown 或 JSON 报告，并按目录和文件列出体积增减。可一次拖入两个 `.app` 直接对比，也可从「最近打开」填充任一对比槽。
- **发布基线** —— 「更多 ▸ 保存发布基线…」记录对比元数据和文件哈希。旧版应用被覆盖后，可在对比槽点击「打开基线…」或拖入 `.swiftlenssnapshot` 文件继续对比。
- **检查详情** —— 内嵌组件可单独查看权限声明、各切片部署信息和直接依赖。主报告可按目标架构和 macOS 版本做静态兼容性检查，列出最大文件，以及 Security framework 提供的严格验签错误路径。
- **拖入或选择**任意 `.app` bundle —— 单窗口即用即走，无列表。带竞态保护：拖入第二个 app 时若前一个还没扫完，旧结果不会覆盖新的。
- **中英双语界面** —— 实时切换 English / 简体中文（跟随系统 / 中文 / English），无需重启；GUI 与 CLI 摘要全部本地化。
- **顶部 header 徽章** —— 点击任意徽章跳转到对应分区：架构 / Agent-or-Background / iOS 移植 / 签名状态 / 有效性 / 公证 / 沙盒 / 隔离；应用名旁还带版本徽章。
- **基本身份** —— `CFBundleIdentifier`、`CFBundleShortVersionString` / `CFBundleVersion`、`CFBundleExecutable`、PackageType、开发语言、`NSPrincipalClass`、版权、版本变体、支持平台。
- **运行环境 & 部署** —— `LSMinimumSystemVersion` **及** `MinimumOSVersion`（iOS / Catalyst 移植包不再漏读；两者都缺失时回退到主可执行文件的 `LC_BUILD_VERSION` / `LC_VERSION_MIN_*` 最低系统版本）、`LSApplicationCategoryType`、高分辨率 / 图形切换 / 安全区 / 突然终止等开关，以及完整构建工具链（`DTSDKName`、`DTPlatformVersion`、`DTXcode`、`BuildMachineOSBuild`、`DTCompiler`）。
- **架构 (Mach-O)** —— 直接解析 fat / universal 头，列出每个切片（`arm64`、`arm64e` / `arm64e.x1` 标注 PAC、`x86_64`、`i386`、`ppc`…），含位数、切片大小、fat 偏移、切片声明的 `minos` 与构建 SDK。通用二进制在 header 拆成独立的 `Universal · arm64 · x86_64` tag。
- **文档类型** —— `CFBundleDocumentTypes` 卡片列表（角色 badge、扩展名、UTIs、handler rank、图标文件），超过 6 项时启用内嵌滚动。
- **URL Schemes**、**Exported / Imported UTIs**、**NSServices**。
- **隐私权限描述 (TCC)** —— 所有 `NS***UsageDescription` 键映射到友好标题 + SF Symbol，未知键有兜底解析。
- **网络安全 / Electron** —— `NSAppTransportSecurity` 例外域、`ElectronAsarIntegrity` 哈希。
- **Quarantine 隔离** —— 通过 `getxattr` 读取 `com.apple.quarantine`，解码 flags / agent / **下载事件 UUID** / 十六进制时间戳为日期，并提供 **复制移除命令** 按钮 —— `xattr -d com.apple.quarantine ...` 写入剪贴板，自己在终端粘贴运行（应用保持沙盒，不动他 app）。
- **扩展属性全列表** —— `listxattr` 枚举所有 xattrs；二进制值（如 `com.apple.macl`）以十六进制展示。
- **代码签名** —— 仅使用 Security framework：基础检查和严格递归验签覆盖所有架构切片，并报告失败的 `OSStatus`。签名有效性、证书推断的分发渠道、公证状态各自显示；随包票据的存在不等同于验证通过。还可查看证书链、指纹、CDHash、签名标志、可信签名时间戳和指定签名要求，或复制手动验签命令。
- **Entitlements** —— 解析后的键值列表 + 原始 XML plist，并提供 **复制 Entitlements XML** 按钮；顶部一行高亮 `com.apple.security.app-sandbox`，高风险 entitlement（disable-library-validation、allow-unsigned-executable-memory、DYLD 环境变量、get-task-allow、debugger、JIT、关闭可执行页保护、temporary-exception）会显示警告图标与说明。
- **内嵌子 bundle** —— 扫描 `Frameworks/`、`EmbeddedFrameworks/`、`SharedFrameworks/`、`SystemFrameworks/`、`PlugIns/`、`XPCServices/`、`Helpers/`、`Extensions/`、`Library/LoginItems/`、`Library/SystemExtensions/`、`Library/LaunchServices/`、`Library/Spotlight/`、`Library/QuickLook/`、`Library/Automator/`，支持 framework 的 `Versions/A/Resources/Info.plist` 布局。每个条目报告 BundleID / 版本 / 签名状态 / 基础与严格验证 / TeamID / 架构 / Runtime Version，并展示 `NSExtensionPointIdentifier` / `NSExtensionPrincipalClass` 与 `XPCService` 类型 / run loop。TeamID 不一致、签名无效、严格验证失败、架构少于主应用时显示警告。
- **Mach-O 依赖** —— 按切片读取 dylib 加载命令和 `LC_RPATH`，展示加载类型、当前版本、兼容版本、解析路径及命中的 `RPATH`。系统路径单列为共享缓存候选。
- **隐私清单与 App Store 收据** —— 扫描主包、子 bundle 与 iOS Wrapper 中的 `PrivacyInfo.xcprivacy`，展示访问的 API 类别与原因码、收集的数据类型、跟踪域名与 `NSPrivacyTracking`；检测 `Contents/_MASReceipt/receipt`。
- **启动项** —— 展示包内 LaunchAgents / LaunchDaemons 的 `Label`、`Program`、`ProgramArguments`、`BundleProgram`、`RunAtLoad` 与 `KeepAlive`，并列出声明的特权辅助程序。
- **Sparkle 自动更新** —— `SUFeedURL`、`SUPublicEDKey`、`SUPublicDSAKeyFile`，以及所有 `SUEnable*` / `SUScheduled*` 开关（秒 ↔ 天自动换算）。
- **AppleScript / Siri / Intents** —— `NSAppleScriptEnabled`、`OSAScriptingDefinition`、`NSUserActivityTypes`、`INIntentsSupported`、`SFSafariCorrespondingIOSAppBundleIdentifier`。
- **iCloud** —— `NSUbiquitousContainers` 按容器完整展开（每个容器 ID 作为小节标题，多容器应用不再被合并成 1 项）。
- **通知** —— `NSUserNotificationAlertStyle` 与三种 UsageDescription。
- **杂项开关** —— 突然 / 自动终止、`LSRequiresCarbon`、`LSRequiresNativeExecution`、`LSMultipleInstancesProhibited`、`LSFileQuarantineEnabled`、`GPUEjectPolicy` / `GPUSelectionPolicy`、`ITSAppUsesNonExemptEncryption`。
- **帮助 / 本地化 / Accent / Spotlight** —— `CFBundleHelpBookName` / `Folder`、`CFBundleLocalizations` 并与实际 `Contents/Resources/*.lproj` 目录扫描合并（多数应用不写该 plist 键）、`NSAccentColorName`、`MDItemKeywords`。
- **iOS 移植包字段** —— `UIDeviceFamily`、`UILaunchStoryboardName`、`UIRequiresFullScreen`、`UISupportedInterfaceOrientations`、`UIStatusBarStyle`、`UIBackgroundModes`、`ASWebAuthenticationSession…`。`Wrapper/<name>.app/` 布局的 iOS 移植包能正确解析。
- **Electron / 构建元数据 / 厂商** —— `ElectronTeamID`、`SourceVersion`、`requiredBuildHash`、`SCMRevision`、`AppIdentifierPrefix`、`CFBundleSpokenName`、`VendorCode`、`OrganizationIdentifier`、`CTFontSuppressAutoDownload`。
- **Bonjour** —— `NSBonjourServices` 原样显示，不再追加 `_…._tcp` 后缀造成重复拼接。
- **文件信息** —— 递归 bundle 体积、修改 / 创建时间、八进制权限、App Store 收据，以及按 `Contents` 一级目录统计的 **体积构成** 与占比。
- **图标检视** —— 独立的「图标」卡片提供棋盘格预览、实际图标文件（来自 `CFBundleIconFile` / `CFBundleIcons` / `CFBundleIconName`，缺失文件会标出）、文件大小、最大像素尺寸、透明通道与色彩空间。`.icns` 中每个图像块都会列出类型码、像素尺寸和字节大小；「图标资源尺寸」表覆盖 16 / 32 / 64 / 128 / 256 / 512 / 1024 px 及对应的 1x / 2x pt，并标出资源实际提供了哪些尺寸。同时展示 macOS 经典 `.icns` 推荐图标网格：1024 × 1024 px 画布、824 × 824 px 主体、四周 100 px 透明边距、185.4 px 连续曲率圆角。点击某个资源尺寸会按该画布尺寸预览图标，并用虚线圆角框标出推荐主体；实际资源与画布尺寸用于区分精确匹配、放大或缩小。可能来自 `Assets.car` 或系统渲染回退的尺寸会显示为「无法枚举」而不是「未提供」。点击预览或文件夹按钮可在 Finder 中显示图标。
- **Info.plist 健康检查** —— 实际 plist 路径、XML / Binary 格式、缺失必需键、主可执行文件与 `_CodeSignature` 资源检查，并展示 `LSMinimumSystemVersionByArchitecture`。
- **版本对比窗口** —— `⌘⇧D` 或「更多 ▸ 版本对比…」打开独立窗口，选择或拖入两个 `.app`。综合 Bundle ID、签名身份、名称和内嵌结构判断，证据不足时可手动继续。支持精确字节数、保留类型的 plist 与 entitlements、按架构的依赖、隐私声明、启动项，以及按相对路径的文件对比；SHA-256 可识别同大小的文件内容变化。
- **文件树** —— 可展开的 bundle 文件树，目录体积递归汇总，经典目录优先排序，标准路径带角色徽章和 ⓘ 悬浮说明。可在 `更多 ▸ 显示文件树` 或设置中隐藏，并记住选择。超大 bundle 的可见树最多 4,000 个节点，体积统计仍为完整值。标题旁的菜单可在仅文件树（默认）、仅面积图或两者同时显示之间切换，并记住选择。面积图按体积成比例绘制，最多展开四层以保持可读性；悬停面积图或文件树行会高亮另一侧的对应项，点击矩形在 Finder 中显示。
- **经典结构帮助标签页** —— `帮助 ▸ 经典结构` 按「容器与代码 / 签名与元数据 / 资源与隐私」三组解释每个标准条目：`Contents/Info.plist`、`MacOS/<CFBundleExecutable>`、`Resources`、`Frameworks`、`SharedFrameworks`、`PlugIns`、`XPCServices`、`Library`、`_CodeSignature/CodeResources`、`PkgInfo`、`embedded.provisionprofile`、`PrivacyInfo.xcprivacy`、`*.lproj`、`Assets.car`、`*.icns`、`_MASReceipt/receipt` 以及 iOS 的 `Wrapper/` 布局。
- **原始 `Info.plist`**（扁平化全键值）与 **合成的 `codesign -dvvv` 输出**，便于调试。plist 中 `Bool` 值正确显示为 `YES` / `NO`，而不再是 `1` / `0`。
- **搜索与导出** —— `⌘F` 搜索检查元数据和全包路径，包括被文件树折叠的条目；结果可跳到对应分区或在 Finder 中显示。支持复制检查报告 JSON（CLI 亦可 `--json`）与 Entitlements XML。
- **最近打开** —— `更多 ▸ 最近打开`（二级菜单）保留最近 10 个 app，并实时标记有效性（有效 / 已失效 / 无效）；点击重新打开，支持移除单项与清空全部。设置中默认开启、可关闭；使用安全作用域书签，重启后仍可只读访问。
- **帮助 sheet** —— 解释 header 上的每一个徽章（分发渠道与公证状态、沙盒、隔离、签名有效性、严格验证、Agent / Background / iOS 移植）；从 `更多 ▸ 帮助` 或菜单 `⌘?` 打开。
- **原生设置窗口** —— 使用 macOS 标准 `Settings` scene，**通用** / **最近打开** 两个标签页：语言（跟随系统 / 中文 / English）、主题、最近打开记录（默认开启），通过 `@AppStorage` 持久化。
- **标准关于面板** —— 系统 About 面板，包含应用图标、版本 / 构建号、版权，以及可点击的仓库 / 许可证链接。
- **由其他应用打开** —— 其他应用（或 Finder 的「打开方式」）可以通过 LaunchServices open-file 事件把 `.app` 交给 SwiftLens，例如 `NSWorkspace.shared.open([url], withApplicationAt: swiftLensURL, configuration:)`。不需要 URL Scheme，沙盒对目标 bundle 的读取权限由系统随事件授予，加载后直接显示在单窗口中。
- **隐藏 CLI 模式** —— `swift run SwiftLens /path/to.app` 打印完整本地化纯文本摘要并退出；`--json` 输出结构化 JSON，便于脚本化。

## 沙盒说明

SwiftLens 自带如下 entitlements：

```xml
com.apple.security.app-sandbox = true
com.apple.security.files.user-selected.read-only = true
com.apple.security.files.bookmarks.app-scope = true
```

这意味着：

- 不会调用 `codesign`、`spctl`、`xattr` 等任何子进程。
- 通过用户从打开面板 / 拖拽进来的 app 文件，可以读取（`SecStaticCodeCheckValidity`、`getxattr`、`listxattr` 在沙盒下都能用），但不能修改其它 app 的 bundle。
- 「最近打开」使用 **security-scoped bookmark**（只读）以便重启后重新打开；仍属于标准 App Sandbox 模型，不会获得写权限。
- 因此「移除隔离」只能以 **复制命令** 按钮方式提供，不能直接代为执行 `xattr -d`。

## 环境要求

- macOS 15.0+
- Xcode 27.x（用于附带的 Xcode 项目），或仅需 Swift 6.0+ 工具链（用于 SPM）

## 构建与运行

### SPM（无需打开 Xcode）

```sh
swift run SwiftLens                            # 启动 GUI
swift run SwiftLens /Applications/Safari.app   # CLI 摘要模式
```

### Xcode 项目（与 SPM 共存）

仓库包含 `SwiftLens.xcodeproj`，由 [xcodegen](https://github.com/yonaskolb/Xcodegen) 从 `project.yml` 生成。新增 / 移除源文件后重新生成：

```sh
xcodegen generate
open SwiftLens.xcodeproj
```

两种构建路径都编译同一份 `Sources/SwiftLens/` 源码。

## 项目结构

```
SwiftLens/
├─ Package.swift                       # SPM 清单
├─ project.yml                         # xcodegen 配置 (Xcode 项目的真相来源)
├─ SwiftLens.xcodeproj/                # 生成的 Xcode 项目 (入库)
├─ SwiftLens/
│  ├─ Info.plist
│  ├─ SwiftLens.entitlements           # app-sandbox + 只读用户文件访问 + bookmarks
│  └─ Assets.xcassets/
│     └─ AppIcon.appiconset/
└─ Sources/SwiftLens/
   ├─ SwiftLensApp.swift               # @main App + AppDelegate (CLI 模式 + Dock 焦点修复)
   ├─ AppState.swift                   # 语言 / 主题 / 最近打开持久化
   ├─ L10n.swift                       # 运行时 zh/en 字符串表 (实时切换)
   ├─ SettingsView.swift               # 原生设置窗口 (通用 / 最近打开)
   ├─ AppMeta.swift                    # 应用元数据 + 标准 About 面板
   ├─ HelpView.swift                   # 帮助 sheet (徽章说明)
   ├─ ContentView.swift                # 拖放壳 + 加载遮罩 (带竞态保护)
   ├─ DetailView.swift                 # 所有信息分区 + header 徽章 + Badge view
   ├─ SharedViews.swift                # RowView / SectionView / PlaceholderRow
   ├─ AppInfo.swift                    # 聚合模型 + loader
   ├─ InfoPlistParser.swift            # Info.plist 解析 + 扁平化 (区分 CFBoolean)
   ├─ QuarantineReader.swift           # com.apple.quarantine 读取 (含 UUID)
   ├─ ExtendedXattrReader.swift        # 全 xattr 枚举
   ├─ ArchitectureReader.swift         # Mach-O / fat 头解析 (识别 arm64e / PAC)
   ├─ MachODependencyReader.swift      # LC_LOAD_DYLIB / LC_RPATH + @rpath 解析
   ├─ CodeSignReader.swift             # 仅用 Security framework:
   │                                    #   SecStaticCodeCheckValidity
   │                                    #   (kSecCSStrictValidate | kSecCSCheckAllArchitectures)
   │                                    #   + SecCodeCopySigningInformation
   ├─ SubBundleScanner.swift           # Frameworks / SharedFrameworks / Helpers / XPC /
   │                                    #   PlugIns / Extensions / Library 扫描
   ├─ PrivacyReader.swift              # TCC 权限描述目录
   ├─ PrivacyManifestReader.swift      # PrivacyInfo.xcprivacy + MAS 收据
   └─ ExtraInfoReader.swift            # Sparkle / AppleScript / iCloud / Bonjour / ...
```

## 许可

MIT —— 见 `LICENSE`。源码按 "as-is" 提供。

## 鸣谢

灵感来自 Bilibili Up 主 [小调mac实验室](https://space.bilibili.com/3632303882373576)。

---

English version: [README.md](./README.md)
