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

    var summary: String {
        switch (hasAppKey, hasAppItem) {
        case (true, true): return "检测到两个目标文件"
        case (true, false): return "缺少 exptappitem.cache"
        case (false, true): return "缺少 exptappkey.cache"
        case (false, false): return "未发现目标缓存文件"
        }
    }
}
