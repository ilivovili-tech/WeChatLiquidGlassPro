import Foundation

enum BackupManager {
    static func importSelectedFolder(_ source: URL) throws -> URL {
        let hasAccess = source.startAccessingSecurityScopedResource()
        guard hasAccess else {
            throw NSError(domain: "BackupManager", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "系统未授予此文件夹访问权限，请在文件选择器中重新选择。"])
        }
        defer { source.stopAccessingSecurityScopedResource() }

        let values = try source.resourceValues(forKeys: [.isDirectoryKey])
        guard values.isDirectory == true else {
            throw NSError(domain: "BackupManager", code: 2,
                          userInfo: [NSLocalizedDescriptionKey: "所选项目不是文件夹。"])
        }

        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let root = documents.appendingPathComponent("ImportedFolders", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let destination = root.appendingPathComponent(UUID().uuidString, isDirectory: true)

        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        var copyError: Error?
        coordinator.coordinate(readingItemAt: source, options: [], error: &coordinationError) { coordinatedURL in
            do { try FileManager.default.copyItem(at: coordinatedURL, to: destination) }
            catch { copyError = error }
        }
        if let copyError {
            try? FileManager.default.removeItem(at: destination)
            throw copyError
        }
        if let coordinationError {
            try? FileManager.default.removeItem(at: destination)
            throw coordinationError
        }
        return destination
    }

    static func backupSelectedFolder(_ source: URL) throws -> URL {
        let values = try source.resourceValues(forKeys: [.isDirectoryKey])
        guard values.isDirectory == true else {
            throw NSError(domain: "BackupManager", code: 3,
                          userInfo: [NSLocalizedDescriptionKey: "待备份项目不存在或不是文件夹，请重新导入。"])
        }
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let root = documents.appendingPathComponent("Backups", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let folder = root.appendingPathComponent("SelectedFolder-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.copyItem(at: source, to: folder)
        return folder
    }

    static func listBackups() throws -> [BackupRecord] {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let root = documents.appendingPathComponent("Backups", isDirectory: true)
        guard FileManager.default.fileExists(atPath: root.path) else { return [] }
        let folders = try FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.creationDateKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        return try folders.compactMap { url in
            let values = try url.resourceValues(forKeys: [.creationDateKey, .isDirectoryKey])
            guard values.isDirectory == true else { return nil }
            let totals = try CacheInspector.measureContents(of: url)
            return BackupRecord(
                url: url,
                fileCount: totals.fileCount,
                totalBytes: totals.totalBytes,
                createdAt: values.creationDate ?? .distantPast
            )
        }.sorted { $0.createdAt > $1.createdAt }
    }

    static func deleteBackup(_ record: BackupRecord) throws {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let backupRoot = documents.appendingPathComponent("Backups", isDirectory: true).standardizedFileURL
        let target = record.url.standardizedFileURL
        guard target.deletingLastPathComponent() == backupRoot else {
            throw NSError(domain: "BackupManager", code: 4,
                          userInfo: [NSLocalizedDescriptionKey: "安全检查失败：只能删除本应用备份目录中的项目。"])
        }
        try FileManager.default.removeItem(at: target)
    }

    static func makeReport(_ lines: [String]) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("WeChatLiquidGlassPro-Diagnostic.txt")
        try lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }
}
