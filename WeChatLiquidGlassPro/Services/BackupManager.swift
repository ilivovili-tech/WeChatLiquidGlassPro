import Foundation

enum BackupManager {
    /// Copies a user-selected Files folder into this app's sandbox while the
    /// security-scoped permission is active. The returned URL is app-owned,
    /// so it remains available for later inspection and backup.
    static func importSelectedFolder(_ source: URL) throws -> URL {
        let hasAccess = source.startAccessingSecurityScopedResource()
        guard hasAccess else {
            throw NSError(
                domain: "BackupManager",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "系统未授予此文件夹访问权限，请在文件选择器中重新选择。"]
            )
        }
        defer { source.stopAccessingSecurityScopedResource() }

        let values = try source.resourceValues(forKeys: [.isDirectoryKey])
        guard values.isDirectory == true else {
            throw NSError(
                domain: "BackupManager",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "所选项目不是文件夹。"]
            )
        }

        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let root = documents.appendingPathComponent("ImportedFolders", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        let destination = root.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        var copyError: Error?

        coordinator.coordinate(readingItemAt: source, options: [], error: &coordinationError) { coordinatedURL in
            do {
                try FileManager.default.copyItem(at: coordinatedURL, to: destination)
            } catch {
                copyError = error
            }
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

    /// Creates a separate backup from the app-owned imported copy.
    static func backupSelectedFolder(_ source: URL) throws -> URL {
        let values = try source.resourceValues(forKeys: [.isDirectoryKey])
        guard values.isDirectory == true else {
            throw NSError(
                domain: "BackupManager",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: "待备份项目不存在或不是文件夹，请重新导入。"]
            )
        }

        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let root = documents.appendingPathComponent("Backups", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        let folder = root.appendingPathComponent("SelectedFolder-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.copyItem(at: source, to: folder)
        return folder
    }

    static func makeReport(_ lines: [String]) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("WeChatLiquidGlassPro-Diagnostic.txt")
        try lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }
}
