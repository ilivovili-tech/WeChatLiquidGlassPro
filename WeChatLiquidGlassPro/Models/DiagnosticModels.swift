import Foundation

struct DiagnosticItem: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let status: Status

    enum Status {
        case good, warning, neutral
    }
}

struct CacheInspection: Identifiable {
    let id = UUID()
    let folderName: String
    let hasAppKey: Bool
    let hasAppItem: Bool
    let fileCount: Int
    let totalBytes: Int64

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: totalBytes, countStyle: .file)
    }

    var summary: String {
        switch (hasAppKey, hasAppItem) {
        case (true, true): return "检测到两个目标文件"
        case (true, false): return "缺少 exptappitem.cache"
        case (false, true): return "缺少 exptappkey.cache"
        case (false, false): return "未发现目标缓存文件"
        }
    }
}

struct BackupRecord: Identifiable {
    let url: URL
    let fileCount: Int
    let totalBytes: Int64
    let createdAt: Date

    var id: String { url.lastPathComponent }
    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: totalBytes, countStyle: .file)
    }
}


struct BackupFileInfo: Identifiable {
    let relativePath: String
    let byteCount: Int64
    let sha256: String

    var id: String { relativePath }
    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: byteCount, countStyle: .file)
    }
}

struct BackupVerificationResult {
    let isValid: Bool
    let checkedFiles: Int
    let message: String
}
