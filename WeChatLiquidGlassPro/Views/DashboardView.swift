import SwiftUI
import UniformTypeIdentifiers

struct DashboardView: View {
    @State private var showFolderPicker = false
    @State private var inspection: CacheInspection?
    @State private var message = "尚未选择文件夹"
    @State private var backupURL: URL?
    @State private var reportURL: URL?
    @State private var backups: [BackupRecord] = []
    @State private var selectedFolder: URL?
    @State private var backupToDelete: BackupRecord?
    @State private var isSimulationData = false
    @State private var detailBackup: BackupRecord?

    private var reportLines: [String] {
        [
            "WeChat Liquid Glass Pro - Diagnostic Report",
            "Generated: \(Date().formatted(date: .complete, time: .standard))",
            "iOS: \(SystemInspector.osVersion)",
            "Build: \(SystemInspector.buildNumber)",
            "Device: \(SystemInspector.deviceModel)",
            "WeChat URL scheme: \(WeChatInspector.isURLSchemeAvailable ? "available" : "not detected")",
            "Selected folder: \(inspection?.folderName ?? "not selected")",
            "File count: \(inspection?.fileCount ?? 0)",
            "Total size: \(inspection?.formattedSize ?? "not measured")",
            "Data source: \(isSimulationData ? "SIMULATED TEST DATA - not real WeChat data" : "user-selected folder; not verified as WeChat-private data")",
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
                    backupHistoryCard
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
            .confirmationDialog(
                "确认删除这份备份？",
                isPresented: Binding(
                    get: { backupToDelete != nil },
                    set: { if !$0 { backupToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("删除备份", role: .destructive) {
                    guard let record = backupToDelete else { return }
                    do {
                        try BackupManager.deleteBackup(record)
                        refreshBackups()
                        message = "备份已删除；原始文件不受影响。"
                    } catch {
                        message = "删除失败：\(error.localizedDescription)"
                    }
                    backupToDelete = nil
                }
                Button("取消", role: .cancel) { backupToDelete = nil }
            } message: {
                Text("只会删除本应用 Backups 目录中的副本，不会删除你在文件 App 中的原始文件。")
            }
            .sheet(item: $detailBackup) { record in
                BackupDetailView(record: record)
            }
            .onAppear { refreshBackups() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("液态玻璃诊断中心").font(.largeTitle.bold())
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
                Text("仅检查你通过系统文件选择器主动授权并导入的文件夹副本，不会扫描微信私有容器。")
                    .font(.footnote).foregroundStyle(.secondary)
                Button { showFolderPicker = true } label: {
                    Label("选择 mmexp 文件夹", systemImage: "folder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    do {
                        let folder = try BackupManager.createSimulationFolder()
                        selectedFolder = folder
                        inspection = try CacheInspector.inspect(folder: folder)
                        isSimulationData = true
                        message = "模拟测试文件夹已生成。全部为虚构文本，不含真实微信数据。"
                        refreshBackups()
                    } catch {
                        message = "生成模拟文件夹失败：\\(error.localizedDescription)"
                    }
                } label: {
                    Label("开始模拟测试（无需测试文件）", systemImage: "testtube.2")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                Text("模拟模式只在本应用沙盒内创建虚构文件，用于测试检查、统计和备份流程。")
                    .font(.caption).foregroundStyle(.secondary)
                if let inspection {
                    if isSimulationData {
                        Label("模拟数据 · 非真实微信缓存", systemImage: "info.circle.fill")
                            .font(.caption).foregroundStyle(.orange)
                    }
                    row("文件夹", inspection.folderName)
                    row("exptappkey.cache", inspection.hasAppKey ? "已找到" : "未找到")
                    row("exptappitem.cache", inspection.hasAppItem ? "已找到" : "未找到")
                    row("文件数量", "\(inspection.fileCount)")
                    row("占用空间", inspection.formattedSize)
                    Text(inspection.summary).font(.footnote).foregroundStyle(.secondary)
                }
            }.padding(.top, 5)
        }
        .glassPanel()
    }

    private var backupCard: some View {
        GroupBox("备份与报告") {
            VStack(alignment: .leading, spacing: 8) {
                Text(isSimulationData ? "当前选中的是本应用生成的模拟文件夹。备份只用于验证流程，不代表读取了微信数据。" : "选择文件夹后会先复制一份到本应用沙盒。备份只处理这份副本，不修改原文件。")
                    .font(.footnote).foregroundStyle(.secondary)
                Button {
                    guard let folder = selectedFolder else {
                        message = "请先选择 mmexp 文件夹。"
                        return
                    }
                    do {
                        backupURL = try BackupManager.backupSelectedFolder(folder)
                        message = "备份已保存到本应用 Documents/Backups。"
                        refreshBackups()
                    } catch {
                        message = "备份失败：\(error.localizedDescription)"
                    }
                } label: {
                    Label(isSimulationData ? "备份模拟文件夹" : "备份已导入的文件夹", systemImage: "lock.doc")
                }
                .disabled(selectedFolder == nil)
                if selectedFolder == nil {
                    Text("请先选择 mmexp 文件夹；导入成功后即可备份。")
                        .font(.caption).foregroundStyle(.secondary)
                }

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

    private var backupHistoryCard: some View {
        GroupBox("本地备份记录") {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("仅显示本应用沙盒内的备份。删除备份不会影响原始文件。")
                        .font(.footnote).foregroundStyle(.secondary)
                    Spacer()
                    Button { refreshBackups() } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("刷新备份记录")
                }
                if backups.isEmpty {
                    Text("暂无备份记录").font(.footnote).foregroundStyle(.secondary)
                } else {
                    ForEach(backups) { record in
                        HStack(alignment: .center, spacing: 8) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(record.url.lastPathComponent)
                                    .font(.caption.monospaced())
                                    .lineLimit(1)
                                Text("\(record.fileCount) 个文件 · \(record.formattedSize) · \(record.createdAt.formatted(date: .numeric, time: .shortened))")
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 4)
                            Button {
                                detailBackup = record
                            } label: {
                                Image(systemName: "doc.text.magnifyingglass")
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("查看备份详情并恢复")
                            Button(role: .destructive) {
                                backupToDelete = record
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("删除此备份")
                        }
                        if record.id != backups.last?.id { Divider() }
                    }
                }
            }
            .padding(.top, 5)
        }
        .glassPanel()
    }

    private var limitationCard: some View {
        GroupBox("重要限制") {
            Text("本工具不会越狱、绕过沙盒、读取其他应用私有容器、伪造授权令牌或直接写入微信实验配置。App Groups 仅授予本应用自己的共享容器访问能力。")
                .font(.footnote).foregroundStyle(.secondary)
                .padding(.top, 5)
        }
        .glassPanel()
    }

    private func refreshBackups() {
        do {
            backups = try BackupManager.listBackups()
        } catch {
            message = "读取备份记录失败：\(error.localizedDescription)"
        }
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
                isSimulationData = false
                inspection = try CacheInspector.inspect(folder: importedURL)
                message = "已安全导入所选文件夹副本，并完成检查。原文件未修改。"
                refreshBackups()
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


private struct BackupDetailView: View {
    let record: BackupRecord
    @Environment(\.dismiss) private var dismiss
    @State private var files: [BackupFileInfo] = []
    @State private var status = "正在读取备份清单…"
    @State private var isVerified = false
    @State private var restoredLocation: String?

    var body: some View {
        NavigationStack {
            List {
                Section("备份信息") {
                    LabeledContent("备份名称", value: record.url.lastPathComponent)
                    LabeledContent("文件数量", value: "\\(record.fileCount)")
                    LabeledContent("占用空间", value: record.formattedSize)
                    Text(status)
                        .font(.footnote)
                        .foregroundStyle(isVerified ? .green : .secondary)
                }

                Section("文件详情") {
                    if files.isEmpty {
                        Text("没有可显示的文件，或此备份来自旧版本。")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else {
                        ForEach(files) { file in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(file.relativePath)
                                    .font(.subheadline)
                                    .textSelection(.enabled)
                                Text("\\(file.formattedSize) · SHA-256: \\(file.sha256.prefix(16))…")
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }

                Section("完整性与恢复") {
                    Button {
                        verify()
                    } label: {
                        Label("校验备份完整性", systemImage: "checkmark.shield")
                    }
                    Button {
                        restore()
                    } label: {
                        Label("恢复到应用内独立目录", systemImage: "arrow.uturn.backward")
                    }
                    .disabled(!isVerified)
                    if let restoredLocation {
                        Text("恢复成功：\\(restoredLocation)")
                            .font(.footnote).foregroundStyle(.green)
                            .textSelection(.enabled)
                    }
                    Text("恢复前必须通过 SHA-256 校验。恢复只写入本应用 Documents/RestoredCopies，不会覆盖备份、原始文件或微信数据。")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("备份详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .onAppear { loadDetails() }
        }
    }

    private func loadDetails() {
        do {
            files = try BackupManager.fileDetails(for: record)
            status = "已读取 \\(files.count) 个文件。请执行完整性校验后再恢复。"
        } catch {
            status = "读取失败：\\(error.localizedDescription)"
        }
    }

    private func verify() {
        do {
            let result = try BackupManager.verifyBackup(record)
            isVerified = result.isValid
            status = result.message
        } catch {
            isVerified = false
            status = "校验失败：\\(error.localizedDescription)"
        }
    }

    private func restore() {
        do {
            let destination = try BackupManager.restoreBackup(record)
            restoredLocation = destination.lastPathComponent
            status = "恢复完成。"
        } catch {
            isVerified = false
            status = "恢复失败：\\(error.localizedDescription)"
        }
    }
}
