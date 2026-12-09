import Foundation

enum CacheInspector {
    /// Inspects only a folder already copied into this app's own container.
    static func inspect(folder url: URL) throws -> CacheInspection {
        let values = try url.resourceValues(forKeys: [.isDirectoryKey])
        guard values.isDirectory == true else {
            throw NSError(
                domain: "CacheInspector",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "所选项目不是文件夹"]
            )
        }

        let names = try FileManager.default.contentsOfDirectory(atPath: url.path)
        let totals = try measureContents(of: url)
        return CacheInspection(
            folderName: url.lastPathComponent,
            hasAppKey: names.contains("exptappkey.cache"),
            hasAppItem: names.contains("exptappitem.cache"),
            fileCount: totals.fileCount,
            totalBytes: totals.totalBytes
        )
    }

    static func measureContents(of folder: URL) throws -> (fileCount: Int, totalBytes: Int64) {
        guard let enumerator = FileManager.default.enumerator(
            at: folder,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey, .isDirectoryKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            throw NSError(
                domain: "CacheInspector",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "无法读取文件夹内容"]
            )
        }

        var count = 0
        var bytes: Int64 = 0
        for case let fileURL as URL in enumerator {
            let values = try fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
            guard values.isRegularFile == true else { continue }
            count += 1
            bytes += Int64(values.fileSize ?? 0)
        }
        return (count, bytes)
    }
}
