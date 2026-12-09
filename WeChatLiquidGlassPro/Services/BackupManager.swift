import Foundation

enum BackupManager {
    static func backupSelectedFolder(_ source: URL) throws -> URL {
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }

        let root = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Backups", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        let formatter = ISO8601DateFormatter()
        let folder = root.appendingPathComponent(
            "SelectedFolder-\(formatter.string(from: Date()).replacingOccurrences(of: ":", with: "-"))",
            isDirectory: true
        )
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
