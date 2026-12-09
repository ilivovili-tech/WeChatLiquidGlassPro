import SwiftUI
import UniformTypeIdentifiers

struct DashboardView: View {
    @State private var showFolderPicker = false
    @State private var inspection: CacheInspection?
    @State private var message = "尚未选择文件夹"
    @State private var backupURL: URL?
    @State private var reportURL: URL?

    private var reportLines: [String] {
        [
            "WeChat Liquid Glass Pro - Diagnostic Report",
            "iOS: \(SystemInspector.osVersion)",
            "Build: \(SystemInspector.buildNumber)",
            "Device: \(SystemInspector.deviceModel)",
            "WeChat URL scheme: \(WeChatInspector.isURLSchemeAvailable ? "available" : "not detected")",
            "Cache folder: \(inspection?.folderName ?? "not selected")",
            "exptappkey.cache: \(inspection?.hasAppKey == true ? "found" : "not confirmed")",
            "exptappitem.cache: \(inspection?.hasAppItem == true ? "found" : "not confirmed")",
            "Note: This app cannot access another app's private container."
        ]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    systemCard
                    wechatCard
                    cacheCard
                    backupCard
                    limitationCard
                    if let backupURL {
                        Text("备份完成：\(backupURL.lastPathComponent)")
                            .font(.footnote).foregroundStyle(.green)
                    }
                    if !message.isEmpty {
                        Text(message).font(.footnote).foregroundStyle(.secondary)
                    }
                    if let reportURL {
                        ShareLink(item: reportURL) {
                            Label("分享诊断报告", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding()
            }
            .background {
                LinearGradient(
                    colors: [
                        Color(uiColor: .systemBackground),
                        Color(uiColor: .secondarySystemBackground),
                        Color(uiColor: .systemGroupedBackground)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            }
            .navigationTitle("WeChat Glass Pro")
            .navigationBarTitleDisplayMode(.inline)
            .fileImporter(isPresented: $showFolderPicker, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
                handleFolder(result)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("液态玻璃诊断中心")
                .font(.largeTitle.bold())
            Text("先检测设备能力，再决定是否存在安全、受支持的适配路径。")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }

    private var systemCard: some View {
        GroupBox("设备与系统") {
            VStack(alignment: .leading, spacing: 10) {
                row("iOS 版本", SystemInspector.osVersion)
                row("Build", SystemInspector.buildNumber)
                row("设备标识", SystemInspector.deviceModel)
            }.padding(.top, 5)
        }
        .glassPanel()
    }

    private var wechatCard: some View {
        GroupBox("微信检测") {
            VStack(alignment: .leading, spacing: 8) {
                Label(WeChatInspector.isURLSchemeAvailable ? "检测到微信" : "未确认微信安装",
                      systemImage: WeChatInspector.isURLSchemeAvailable ? "checkmark.circle.fill" : "questionmark.circle")
                    .foregroundStyle(WeChatInspector.isURLSchemeAvailable ? .green : .orange)
                Text(WeChatInspector.explanation).font(.footnote).foregroundStyle(.secondary)
                Text("微信版本号无法由普通 iOS 应用可靠读取，请以微信「我 → 设置 → 关于微信」为准。")
                    .font(.footnote).foregroundStyle(.secondary)
            }.padding(.top, 5)
        }
        .glassPanel()
    }

    private var cacheCard: some View {
        GroupBox("实验缓存结构检查") {
            VStack(alignment: .leading, spacing: 10) {
                Text("仅检查你通过系统文件选择器主动授权的文件夹，不会扫描微信私有容器。")
                    .font(.footnote).foregroundStyle(.secondary)
                Button { showFolderPicker = true } label: {
                    Label("选择 mmexp 文件夹", systemImage: "folder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                if let inspection {
                    row("文件夹", inspection.folderName)
                    row("exptappkey.cache", inspection.hasAppKey ? "已找到" : "未找到")
                    row("exptappitem.cache", inspection.hasAppItem ? "已找到" : "未找到")
                    Text(inspection.summary).font(.footnote).foregroundStyle(.secondary)
                }
            }.padding(.top, 5)
        }
        .glassPanel()
    }

    private var backupCard: some View {
        GroupBox("备份与恢复") {
            VStack(alignment: .leading, spacing: 8) {
                Text("选择文件夹后会先复制一份到本应用沙盒，之后可对这份副本生成备份。不会触碰微信沙盒，也不会修改原文件。")
                    .font(.footnote).foregroundStyle(.secondary)
                Button {
                    guard let folder = selectedFolder else {
                        message = "请先选择 mmexp 文件夹。"
                        return
                    }
                    do {
                        backupURL = try BackupManager.backupSelectedFolder(folder)
                        message = "已将所选文件夹复制到本应用 Documents/Backups。"
                    } catch {
                        message = "备份失败：\(error.localizedDescription)"
                    }
                } label: {
                    Label("备份已导入的文件夹", systemImage: "lock.doc")
                }
                .disabled(selectedFolder == nil)
                Button {
                    do {
                        reportURL = try BackupManager.makeReport(reportLines)
                        message = "诊断报告已生成。"
                    } catch {
                        message = "报告生成失败：\(error.localizedDescription)"
                    }
                } label: {
                    Label("生成诊断报告", systemImage: "doc.text")
                }
            }.padding(.top, 5)
        }
        .glassPanel()
    }

    @State private var selectedFolder: URL?

    private var limitationCard: some View {
        GroupBox("重要限制") {
            Text("本工具不会越狱、绕过沙盒、读取其他应用私有容器、伪造授权令牌或直接写入微信实验配置。App Groups 仅授予本应用自己的共享容器访问能力。")
                .font(.footnote).foregroundStyle(.secondary)
                .padding(.top, 5)
        }
        .glassPanel()
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.system(.body, design: .monospaced)).multilineTextAlignment(.trailing)
        }
    }

    private func handleFolder(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                let importedURL = try BackupManager.importSelectedFolder(url)
                selectedFolder = importedURL
                inspection = try CacheInspector.inspect(folder: importedURL)
                message = "已安全导入所选文件夹副本，并完成检查。原文件未修改。"
            } catch {
                selectedFolder = nil
                inspection = nil
                message = "导入或检查失败：\(error.localizedDescription)"
            }
        case .failure(let error):
            message = "未能选择文件夹：\(error.localizedDescription)"
        }
    }
}


private extension View {
    func glassPanel() -> some View {
        self
            .padding(5)
            .background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(.white.opacity(0.28), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.06), radius: 14, x: 0, y: 7)
    }
}
