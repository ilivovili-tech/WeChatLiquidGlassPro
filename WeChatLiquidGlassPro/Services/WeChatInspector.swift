import Foundation
import UIKit

enum WeChatInspector {
    static var isURLSchemeAvailable: Bool {
        guard let url = URL(string: "weixin://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    static var explanation: String {
        isURLSchemeAvailable
        ? "检测到微信 URL Scheme 响应。iOS 不向普通应用公开微信安装版本号。"
        : "未检测到微信 URL Scheme 响应；可能未安装微信，或系统未允许查询。"
    }
}
