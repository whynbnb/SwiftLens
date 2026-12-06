import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// 主界面 — 即用即走：拖入或选择一个 .app bundle 直接展示详情。
struct ContentView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow
    @AppStorage("swiftlens.twoColumnReport") private var twoColumnReport = false
    @State private var info: AppInfo?
    @State private var loading: Bool = false
    @State private var dropHover: Bool = false
    @State private var lastError: String?
    @State private var spinnerSpin: Bool = false   // 持续旋转的触发开关
    @State private var loadID: UInt = 0            // 加载请求 token, 防止旧任务覆盖新结果
    @State private var pendingTitle: String?       // 加载中显示的目标 app 名
    @State private var savingBaseline = false
    @State private var savedBaseline: URL?
    @State private var baselineError = false

    var body: some View {
        Group {
            if loading {
                // 加载期间不渲染旧 DetailView，避免它继续控制窗口标题
                Color.clear
            } else if let info = info {
                DetailView(info: info, twoColumnReport: twoColumnReport)
                    .id("\(appState.language.rawValue)-\(info.bundleURL.path)")
            } else {
                placeholder
                    .id(appState.language.rawValue)
            }
        }
        .overlay {
            if loading { loadingOverlay }
        }
        .background(
            // 整窗拖放接收器
            DropZoneView(
                isHovered: $dropHover,
                onDrop: { urls in
                    if urls.count == 2 {
                        appState.pendingComparison = urls
                        openWindow(id: "compare")
                    } else if let url = urls.first {
                        handle(url: url, securityScoped: url.startAccessingSecurityScopedResource())
                    }
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        )
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { openPanel() } label: {
                    Label(L10n.t(.openApp), systemImage: "square.and.arrow.down")
                }
                .help(L10n.t(.openApp))
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    let recents = appState.recentApps
                    if appState.recentAppsEnabled, !recents.isEmpty {
                        Menu {
                            ForEach(recents) { entry in
                                let status = appState.recentAppStatus(entry)
                                Button {
                                    openRecent(entry)
                                } label: {
                                    Label(recentText(entry, status: status),
                                          systemImage: status.icon)
                                }
                                .disabled(status != .valid)
                            }
                            Divider()
                            Menu(L10n.t(.removeRecent)) {
                                ForEach(recents) { entry in
                                    Button(entry.name) {
                                        appState.removeRecentApp(path: entry.path)
                                    }
                                }
                            }
                            Button(L10n.t(.clearRecentApps)) {
                                appState.clearRecentApps()
                            }
                        } label: {
                            Label(L10n.t(.recentApps), systemImage: "clock.arrow.circlepath")
                        }
                        Divider()
                    }
                    if let info {
                        Button {
                            let url = appState.readingURL(for: info.bundleURL, bookmark: appState.currentAppBookmark)
                            handle(url: url, securityScoped: url.startAccessingSecurityScopedResource())
                        } label: {
                            Label(L10n.t(.rescanApp), systemImage: "arrow.clockwise")
                        }
                        .keyboardShortcut("r", modifiers: .command)
                        .disabled(loading)
                        Button {
                            saveBaseline(for: info.bundleURL)
                        } label: {
                            Label(L10n.t(savingBaseline ? .savingSnapshot : .saveSnapshot), systemImage: "clock.badge.checkmark")
                        }
                        .disabled(loading || savingBaseline)
                        Button {
                            NSWorkspace.shared.activateFileViewerSelecting([info.bundleURL])
                        } label: {
                            Label(L10n.t(.revealInFinder), systemImage: "folder")
                        }
                        Button {
                            copyToPasteboard(info.summaryText)
                        } label: {
                            Label(L10n.t(.copySummary), systemImage: "doc.on.doc")
                        }
                        Button {
                            copyToPasteboard(info.jsonSummary)
                        } label: {
                            Label(L10n.t(.copyJSON), systemImage: "curlybraces")
                        }
                        Button {
                            NotificationCenter.default.post(name: .focusSearch, object: nil)
                        } label: {
                            Label(L10n.t(.search), systemImage: "magnifyingglass")
                        }
                        .keyboardShortcut("f", modifiers: .command)
                        Divider()
                        Button {
                            reset()
                        } label: {
                            Label(L10n.t(.clear), systemImage: "arrow.uturn.backward")
                        }
                        Divider()
                    }
                    Divider()
                    Toggle(L10n.t(.showFileTree), isOn: $appState.showFileTree)
                    Toggle(L10n.t(.twoColumnReport), isOn: $twoColumnReport)
                    Divider()
                    Button {
                        openWindow(id: "compare")
                    } label: {
                        Label(L10n.t(.compareVersions), systemImage: "rectangle.split.2x1")
                    }
                    Divider()
                    Button {
                        openSettings()
                    } label: {
                        Label(L10n.t(.settings), systemImage: "gearshape")
                    }
                    Button {
                        NotificationCenter.default.post(name: .openHelp, object: nil)
                    } label: {
                        Label(L10n.t(.help), systemImage: "questionmark.circle")
                    }
                } label: {
                    Label(L10n.t(.more), systemImage: "ellipsis.circle")
                }
                .help(L10n.t(.more))
            }
        }
        .navigationTitle(windowTitle)
        .onAppear { consumePendingOpen() }
        .onChange(of: appState.pendingOpenURL) { _, _ in consumePendingOpen() }
        .alert(L10n.t(.inspectionFailed), isPresented: Binding(
            get: { info != nil && lastError != nil },
            set: { if !$0 { lastError = nil } }
        )) {
            Button(L10n.t(.close), role: .cancel) { lastError = nil }
        } message: {
            Text(lastError ?? "")
        }
        .alert(L10n.t(.snapshotSaved), isPresented: Binding(
            get: { savedBaseline != nil }, set: { if !$0 { savedBaseline = nil } }
        ), presenting: savedBaseline) { url in
            Button(L10n.t(.revealInFinder)) { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            Button(L10n.t(.close), role: .cancel) { savedBaseline = nil }
        } message: { url in
            Text(url.deletingPathExtension().lastPathComponent)
        }
        .alert(L10n.t(.snapshotSaveFailed), isPresented: $baselineError) {
            Button(L10n.t(.close), role: .cancel) {}
        }
        // 设置 sheet 现在由 SwiftLensApp 统一管理，工具栏按钮只负责发通知
    }

    /// 消费 AppDelegate 从 open-file 事件放入的 URL（启动时可能早于窗口出现）。
    private func consumePendingOpen() {
        guard let url = appState.pendingOpenURL else { return }
        appState.pendingOpenURL = nil
        handle(url: url)
    }

    private var windowTitle: String {
        if loading, let pendingTitle, !pendingTitle.isEmpty {
            return pendingTitle
        }
        if let info {
            return info.displayName ?? info.bundleName ?? info.bundleURL.lastPathComponent
        }
        return L10n.t(.appName)
    }

    private var placeholder: some View {
        VStack(spacing: 22) {
            Image(systemName: "app.badge")
                .font(.system(size: 110, weight: .light))
                .foregroundStyle(dropHover ? Color.accentColor : Color.secondary)
                .scaleEffect(dropHover ? 1.08 : 1.0)
                .animation(.easeInOut(duration: 0.25), value: dropHover)
            Text(dropHover ? L10n.t(.placeholderRelease) : L10n.t(.placeholderDrop))
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(dropHover ? Color.accentColor : Color.primary)
            Text(L10n.t(.placeholderPick))
                .font(.system(.body))
                .foregroundStyle(.secondary)
            Text(L10n.t(.dropPairHint)).font(.caption).foregroundStyle(.secondary)
            if let err = lastError {
                Text(err)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(
                    dropHover ? Color.accentColor : Color.secondary.opacity(0.4),
                    style: StrokeStyle(lineWidth: 2, dash: [8, 6])
                )
                .padding(dropHover ? 8 : 28)
        )
        .transition(.opacity)
    }

    // MARK: - 加载遮罩
    private var loadingOverlay: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(.quaternary, lineWidth: 6)
                Circle()
                    .trim(from: 0, to: 0.75)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(spinnerSpin ? 360 : 0))   // 持续旋转
                    .animation(
                        .linear(duration: 0.9)
                            .repeatForever(autoreverses: false),
                        value: spinnerSpin
                    )
            }
            .frame(width: 96, height: 96)
            Text(L10n.t(.analyzing))
                .font(.system(.title3, design: .default).bold())
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial)
        .transition(.opacity)
        .onAppear {
            // appear 时启动连续旋转；下一 runloop 再翻转，避免初值 0 与最终值相同被 SwiftUI 优化掉
            DispatchQueue.main.async { spinnerSpin = true }
        }
        .onDisappear { spinnerSpin = false }
    }

    // MARK: - Actions
    private func recentText(_ entry: RecentAppEntry, status: RecentAppStatus) -> String {
        status == .valid ? entry.name : "\(entry.name) — \(status.localizedName)"
    }

    private func saveBaseline(for url: URL) {
        let work = appState.readingURL(for: url, bookmark: appState.currentAppBookmark)
        savingBaseline = true
        DispatchQueue.global(qos: .userInitiated).async {
            let file = try? ComparisonSnapshot.capture(work).saveBaseline()
            DispatchQueue.main.async {
                savingBaseline = false
                savedBaseline = file
                baselineError = file == nil
            }
        }
    }

    private func openPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.application]
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.canCreateDirectories = false
        panel.treatsFilePackagesAsDirectories = false
        panel.title = L10n.t(.pickAppPanelTitle)
        if panel.runModal() == .OK, let url = panel.url {
            handle(url: url)
        }
    }

    private func handle(url: URL, securityScoped: Bool = false) {
        guard url.pathExtension.lowercased() == "app" else {
            if securityScoped { url.stopAccessingSecurityScopedResource() }
            lastError = L10n.t(.invalidApp) + ": \(url.lastPathComponent)"
            return
        }
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            if securityScoped { url.stopAccessingSecurityScopedResource() }
            lastError = L10n.t(.fileMissing) + ": \(url.path)"
            return
        }
        guard isDirectory.boolValue else {
            if securityScoped { url.stopAccessingSecurityScopedResource() }
            lastError = L10n.t(.invalidApp) + ": \(url.lastPathComponent)"
            return
        }
        lastError = nil
        pendingTitle = url.deletingPathExtension().lastPathComponent
        loading = true
        loadID &+= 1
        let currentID = loadID
        let work = url
        // 在仍有访问权限时创建安全作用域书签，供「最近打开」与版本对比窗口使用
        let bookmark = try? url.bookmarkData(
            options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        DispatchQueue.global(qos: .userInitiated).async {
            let result = AppInfoLoader.load(url: work)
            if securityScoped { work.stopAccessingSecurityScopedResource() }
            DispatchQueue.main.async {
                // 只接受最新一次请求的结果, 丢弃过期任务
                guard currentID == loadID else { return }
                self.pendingTitle = nil
                self.info = result
                self.loading = false
                self.appState.currentAppBookmark = bookmark
                self.appState.currentAppURL = work
                self.appState.recordRecentApp(
                    url: work,
                    name: result.displayName ?? result.bundleName
                        ?? work.deletingPathExtension().lastPathComponent,
                    bundleID: result.bundleIdentifier,
                    bookmark: bookmark
                )
                // 加载完成后把应用拉到前台并使窗口获得焦点
                NSApp.activate(ignoringOtherApps: true)
                NSApp.windows.first(where: { $0.canBecomeKey })?.makeKeyAndOrderFront(nil)
            }
        }
    }

    private func openRecent(_ entry: RecentAppEntry) {
        guard let url = appState.resolveRecentAppURL(entry) else { return }
        let accessed = url.startAccessingSecurityScopedResource()
        handle(url: url, securityScoped: accessed)
    }

    private func reset() {
        // 使在飞的加载任务失效, 否则清空后旧结果会把界面重新填上
        loadID &+= 1
        info = nil
        lastError = nil
        pendingTitle = nil
        loading = false
        appState.currentAppURL = nil
        appState.currentAppBookmark = nil
    }
}

// MARK: - DropZoneView
private struct DropZoneView: NSViewRepresentable {
    @Binding var isHovered: Bool
    let onDrop: ([URL]) -> Void

    func makeNSView(context: Context) -> DropNSView {
        let v = DropNSView()
        v.onDrop = onDrop
        v.onHoverChange = { isHovered = $0 }
        return v
    }

    func updateNSView(_ nsView: DropNSView, context: Context) {
        nsView.onDrop = onDrop
        nsView.onHoverChange = { isHovered = $0 }
    }
}

@MainActor
private final class DropNSView: NSView {
    var onDrop: (([URL]) -> Void)?
    var onHoverChange: ((Bool) -> Void)?

    required init?(coder: NSCoder) { super.init(coder: coder) }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        registerForDraggedTypes([.fileURL])
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let ok = !extractedURLs(from: sender).isEmpty
        onHoverChange?(ok)
        return ok ? .copy : []
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        let ok = !extractedURLs(from: sender).isEmpty
        return ok ? .copy : []
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        onHoverChange?(false)
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let urls = extractedURLs(from: sender)
        guard !urls.isEmpty else { return false }
        onHoverChange?(false)
        onDrop?(urls)
        return true
    }

    private func extractedURLs(from sender: NSDraggingInfo) -> [URL] {
        guard let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL],
              (1...2).contains(urls.count), urls.allSatisfy({ $0.isFileURL && $0.pathExtension.lowercased() == "app" })
        else { return [] }
        return urls
    }
}
