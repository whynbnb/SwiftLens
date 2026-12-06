import Foundation

// MARK: - Info.plist 解析

/// 从 .app bundle 的 Info.plist 中读取所有键值，并解析常用字段。
enum InfoPlistParser {

    /// 读取 .app bundle 的 Info.plist 为字典。
    /// 支持两种 bundle 布局:
    ///   - 标准 macOS: Contents/Info.plist
    ///   - iOS 应用 (Apple Silicon "iTMSTransporter" Wrapper): Wrapper/<name>.app/Info.plist
    static func read(at url: URL) -> (values: [String: Any], format: String)? {
        var format = PropertyListSerialization.PropertyListFormat.xml
        guard let data = try? Data(contentsOf: url),
              let values = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: &format) as? [String: Any]
        else { return nil }
        switch format {
        case .xml: return (values, "XML")
        case .binary: return (values, "Binary")
        case .openStep: return (values, "OpenStep")
        default: return (values, "Unknown")
        }
    }

    /// 定位实际使用的 Info.plist（标准布局或 iOS Wrapper 布局）。
    static func plistURL(at bundleURL: URL) -> URL? {
        let standard = bundleURL.appendingPathComponent("Contents/Info.plist")
        if FileManager.default.fileExists(atPath: standard.path) { return standard }
        let wrapperDir = bundleURL.appendingPathComponent("Wrapper")
        if let entries = try? FileManager.default.contentsOfDirectory(atPath: wrapperDir.path) {
            for name in entries.sorted() where name.hasSuffix(".app") {
                let iosPlist = wrapperDir.appendingPathComponent("\(name)/Info.plist")
                if FileManager.default.fileExists(atPath: iosPlist.path) { return iosPlist }
            }
        }
        let flat = bundleURL.appendingPathComponent("Info.plist")
        return FileManager.default.fileExists(atPath: flat.path) ? flat : nil
    }

    static func isExecutable(_ url: URL, inside bundleURL: URL) -> Bool {
        let resolved = url.resolvingSymlinksInPath().standardizedFileURL
        let root = bundleURL.resolvingSymlinksInPath().standardizedFileURL
        guard resolved.path.hasPrefix(root.path + "/"),
              (try? resolved.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { return false }
        return FileManager.default.isExecutableFile(atPath: resolved.path)
    }

    /// 将任意 plist 值规整为可展示字符串。
    static func describe(_ value: Any) -> String {
        if let s = value as? String { return s }
        // plist 中 Bool 经 PropertyListSerialization 加载后是 CFBoolean (NSNumber 子类),
        // 单纯 `as? Bool` 或 `as? NSNumber` 都不可靠: NSNumber(value:1) as? Bool 也会成功。
        // 用 CFGetTypeID 区分真正的布尔: 只有 CFBoolean 才走 YES/NO 分支。
        if let n = value as? NSNumber, CFGetTypeID(n) == CFBooleanGetTypeID() {
            return n.boolValue ? "YES" : "NO"
        }
        if let n = value as? NSNumber { return n.stringValue }
        if let d = value as? Data { return "Data (\(d.count) bytes)" }
        if let date = value as? Date { return ISO8601DateFormatter().string(from: date) }
        if let arr = value as? [Any] {
            return arr.map { describe($0) }.joined(separator: ", ")
        }
        if let dict = value as? [String: Any] {
            return dict.sorted { $0.key < $1.key }.map { "\($0.key): \(describe($0.value))" }.joined(separator: ", ")
        }
        return String(describing: value)
    }

    /// 把 plist 字典扁平化为 (key, value) 排序列表，嵌套字典以 "a.b.c" 形式展开。
    static func flatten(_ dict: [String: Any], prefix: String = "") -> [(String, String)] {
        var rows: [(String, String)] = []
        let keys = dict.keys.sorted()
        for key in keys {
            let fullKey = prefix.isEmpty ? key : "\(prefix).\(key)"
            let value = dict[key]
            if let nested = value as? [String: Any] {
                rows.append(contentsOf: flatten(nested, prefix: fullKey))
            } else if let arr = value as? [Any] {
                if arr.contains(where: { $0 is [String: Any] }) {
                    for (i, el) in arr.enumerated() {
                        if let d = el as? [String: Any] {
                            rows.append(contentsOf: flatten(d, prefix: "\(fullKey)[\(i)]"))
                        } else {
                            rows.append(("\(fullKey)[\(i)]", describe(el)))
                        }
                    }
                } else {
                    rows.append((fullKey, describe(arr)))
                }
            } else {
                rows.append((fullKey, describe(value ?? "")))
            }
        }
        return rows
    }

    enum PathComponent: Hashable {
        case key(String)
        case index(Int)
    }

    /// 保留原始路径和属性列表类型；展示文本不参与相等性判断。
    static func comparisonValues(_ dict: [String: Any]) -> [[PathComponent]: Any] {
        var values: [[PathComponent]: Any] = [:]
        func visit(_ value: Any, at path: [PathComponent]) {
            if let children = value as? [String: Any], !children.isEmpty {
                for (key, child) in children { visit(child, at: path + [.key(key)]) }
            } else if let children = value as? [Any], children.contains(where: { $0 is [String: Any] || $0 is [Any] }) {
                for (index, child) in children.enumerated() { visit(child, at: path + [.index(index)]) }
            } else {
                values[path] = value
            }
        }
        for (key, value) in dict { visit(value, at: [.key(key)]) }
        return values
    }

    static func comparisonLabel(_ path: [PathComponent]) -> String {
        path.reduce(into: "") { label, part in
            switch part {
            case .index(let index): label += "[\(index)]"
            case .key(let key):
                if key.isEmpty || key.contains(".") || key.contains("[") || key.contains("]") || key.contains("\"") {
                    label += "[\(String(reflecting: key))]"
                } else {
                    label += label.isEmpty ? key : ".\(key)"
                }
            }
        }
    }

    static func comparisonDisplay(_ value: Any) -> String {
        if let data = value as? Data { return data.base64EncodedString().isEmpty ? "Data (0 bytes)" : "Base64: " + data.base64EncodedString() }
        if let array = value as? [Any] { return "[" + array.map(comparisonDisplay).joined(separator: ", ") + "]" }
        if let dict = value as? [String: Any] {
            return "{" + dict.keys.sorted().compactMap { key in
                dict[key].map { "\(String(reflecting: key)): \(comparisonDisplay($0))" }
            }.joined(separator: ", ") + "}"
        }
        if let string = value as? String { return String(reflecting: string) }
        if let date = value as? Date { return date.formatted(.iso8601.time(includingFractionalSeconds: true)) }
        return describe(value)
    }
}
