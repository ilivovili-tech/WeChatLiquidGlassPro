import Foundation

enum CacheInspector {
    static func inspect(folder url: URL) throws -> CacheInspection {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }

        let values = try url.resourceValues(forKeys: [.isDirectoryKey])
        guard values.isDirectory == true else {
            throw NSError(domain: "CacheInspector", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "所选项目不是文件夹"])
        }

        let names = try FileManager.default.contentsOfDirectory(atPath: url.path)
        return CacheInspection(
            folderName: url.lastPathComponent,
            hasAppKey: names.contains("exptappkey.cache"),
            hasAppItem: names.contains("exptappitem.cache")
        )
    }
}
