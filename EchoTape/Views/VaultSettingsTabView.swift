import StoreKit
import SwiftUI

struct VaultSettingsTabView: View {
    @EnvironmentObject var store: JournalStore
    @EnvironmentObject var voiceEngine: VoiceJournalEngine
    @EnvironmentObject var storeManager: StoreManager

    @State private var showResetAlert: Bool = false
    @State private var showClearDemoAlert: Bool = false

    private var totalStorageString: String {
        let totalBytes = voiceEngine.totalAudioStorageBytes() + store.journalJSONStorageBytes()
        if totalBytes < 1024 {
            return "\(totalBytes) B"
        } else if totalBytes < 1024 * 1024 {
            return String(format: "%.1f KB", Double(totalBytes) / 1024.0)
        } else {
            return String(format: "%.2f MB", Double(totalBytes) / (1024.0 * 1024.0))
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                privacyVaultBadgeCard
                proMembershipCard
                exportVaultCard
                studioPreferencesCard
                archiveMaintenanceCard
                Spacer(minLength: 28)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .alert(
            L("Clear Demo Sample Tapes?", "清除示例磁带？", lang: store.language),
            isPresented: $showClearDemoAlert
        ) {
            Button(L("Cancel", "取消", lang: store.language), role: .cancel) {}
            Button(L("Remove Samples", "移除示例", lang: store.language), role: .destructive) {
                store.clearDemoData(voiceEngine: voiceEngine)
            }
        } message: {
            Text(L("Only the 3 pre-seeded demo tapes will be removed. Your personal recordings remain untouched.", "仅移除预置的 3 盘示例磁带，你亲自录制的磁带不会受影响。", lang: store.language))
        }
        .alert(
            L("Reset Entire Local Vault?", "清空全部本地磁带？", lang: store.language),
            isPresented: $showResetAlert
        ) {
            Button(L("Cancel", "取消", lang: store.language), role: .cancel) {}
            Button(L("Erase All", "全部清空", lang: store.language), role: .destructive) {
                store.resetVault(voiceEngine: voiceEngine)
            }
        } message: {
            Text(L("All local recordings and transcripts will be permanently deleted from this iPhone.", "此设备上的所有录音和文字档案将被永久删除，无法恢复。", lang: store.language))
        }
    }

    // MARK: - 100% Local Privacy Badge Card

    private var privacyVaultBadgeCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(EchoTheme.sage.opacity(0.22))
                        .frame(width: 48, height: 48)
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(EchoTheme.sage)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(L("100% ON-DEVICE PRIVACY VAULT", "100% 端侧隐私保险箱", lang: store.language))
                        .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                        .tracking(0.9)
                        .foregroundColor(EchoTheme.sage)
                    Text(L("0 KB uploaded to servers", "已上传至云端服务器：0 KB", lang: store.language))
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundColor(EchoTheme.creamInk)
                }
            }

            Text(L(
                "Every voice recording (.m4a), speech recognition transcript, and NaturalLanguage mood reflection stays strictly inside your iPhone's sandbox. Zero accounts, zero cloud APIs, zero tracking.",
                "你的每一段录音（.m4a）、本地语音转写和 NaturalLanguage 情绪分析全部只在你的 iPhone 沙盒中运行与保存。无需账号、零云端请求、零追踪。",
                lang: store.language
            ))
            .font(.system(size: 13))
            .foregroundColor(EchoTheme.stoneMuted)
            .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                vaultPill(label: L("Cloud Sync", "云端上传", lang: store.language), value: "0 KB", color: EchoTheme.sage)
                vaultPill(label: L("On-Device Data", "本地存储", lang: store.language), value: totalStorageString, color: EchoTheme.amber)
                vaultPill(label: L("Saved Tapes", "本地磁带", lang: store.language), value: "\(store.entries.count)", color: EchoTheme.lavender)
            }
        }
        .padding(16)
        .analogSurface(cornerRadius: 20, highlight: EchoTheme.sage.opacity(0.6))
    }

    private func vaultPill(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(EchoTheme.stoneMuted)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(EchoTheme.espressoDeep))
    }

    // MARK: - StoreKit 2 EchoTape Pro Card

    private var proMembershipCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(EchoTheme.gold)
                    Text("EchoTape Pro")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundColor(EchoTheme.creamInk)
                }
                Spacer()
                Text(storeManager.isProUnlocked
                     ? L("ACTIVE", "已开通", lang: store.language)
                     : L("ANALOG STUDIO", "工作室会员", lang: store.language))
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundColor(storeManager.isProUnlocked ? EchoTheme.sage : EchoTheme.gold)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill((storeManager.isProUnlocked ? EchoTheme.sage : EchoTheme.gold).opacity(0.18)))
            }

            VStack(alignment: .leading, spacing: 7) {
                proPerkRow(L("Unlimited 35mm Film Stocks & Ultra-HD Exports", "无限高清 35mm 胶片画框与日签导出", lang: store.language))
                proPerkRow(L("Deep Yearly Mood Spectrum & Theme Archive", "年度情绪光谱长卷与深度主题洞察", lang: store.language))
                proPerkRow(L("Support 100% Independent Zero-Tracking Craft", "支持 100% 离线零追踪独立应用开发", lang: store.language))
            }

            if storeManager.isProUnlocked {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(EchoTheme.sage)
                    Text(L("Thank you for supporting EchoTape Pro!", "感谢支持 EchoTape Pro，全部权益已解锁！", lang: store.language))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(EchoTheme.creamInk)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(EchoTheme.sage.opacity(0.16)))
            } else if !storeManager.products.isEmpty {
                VStack(spacing: 8) {
                    ForEach(storeManager.products, id: \.id) { product in
                        Button {
                            Task {
                                await storeManager.purchase(product)
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(product.displayName)
                                        .font(.system(size: 14, weight: .bold))
                                    Text(product.description)
                                        .font(.system(size: 11))
                                        .opacity(0.8)
                                }
                                Spacer()
                                Text(product.displayPrice)
                                    .font(.system(size: 14, weight: .heavy, design: .monospaced))
                            }
                            .foregroundColor(EchoTheme.parchmentInk)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(EchoTheme.parchment))
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                // Graceful fallback when StoreKit sandbox products are not yet published on App Store Connect
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L("Monthly Studio", "月度工作室", lang: store.language))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(EchoTheme.creamInk)
                        Text("$2.99 / mo")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(EchoTheme.gold)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(EchoTheme.espressoDeep))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(L("Lifetime Tape", "终身买断", lang: store.language))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(EchoTheme.creamInk)
                        Text("$19.99")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(EchoTheme.amber)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(EchoTheme.espressoDeep))
                }

                Text(L(
                    "All core recording, transcription, mood spectrum & 35mm film cards are unlocked in this TestFlight preview. StoreKit 2 purchases activate automatically once published.",
                    "当前 TestFlight 预览版已开放全部核心录音、离线转写、情绪光谱与胶片日签功能；上架后将自动连接 StoreKit 2 内购。",
                    lang: store.language
                ))
                .font(.system(size: 11.5))
                .foregroundColor(EchoTheme.stoneMuted)
            }

            HStack {
                Button {
                    Task { await storeManager.restorePurchases() }
                } label: {
                    Text(L("Restore Purchases", "恢复购买", lang: store.language))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(EchoTheme.amber)
                }
                .buttonStyle(.plain)

                Spacer()

                if storeManager.isLoading {
                    ProgressView()
                        .tint(EchoTheme.amber)
                }
            }

            if let msg = storeManager.statusMessage {
                Text(msg.value(store.language))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(EchoTheme.sage)
            }
        }
        .padding(16)
        .analogSurface(cornerRadius: 20, highlight: EchoTheme.gold.opacity(0.5))
    }

    private func proPerkRow(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 12))
                .foregroundColor(EchoTheme.gold)
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(EchoTheme.creamInk.opacity(0.9))
        }
    }

    // MARK: - Local Export (Markdown & JSON)

    private var exportVaultCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("EXPORT LOCAL ARCHIVE", "导出本地文字档案", lang: store.language))
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundColor(EchoTheme.stoneMuted)

            HStack(spacing: 10) {
                ShareLink(
                    item: store.exportMarkdown(),
                    subject: Text("EchoTape Journal Archive (Markdown)"),
                    message: Text(L("Exported 100% locally from EchoTape.", "由 EchoTape 回声磁带本地导出。", lang: store.language))
                ) {
                    Label(L("Markdown", "导出 Markdown", lang: store.language), systemImage: "doc.text")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(EchoTheme.parchmentInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 13).fill(EchoTheme.parchment))
                }

                ShareLink(
                    item: store.exportJSON(),
                    subject: Text("EchoTape Journal Archive (JSON)"),
                    message: Text(L("Structured JSON backup from EchoTape.", "EchoTape 结构化 JSON 本地备份。", lang: store.language))
                ) {
                    Label(L("JSON Backup", "导出 JSON", lang: store.language), systemImage: "curlybraces")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(EchoTheme.creamInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 13).fill(EchoTheme.studioCardElevated))
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(EchoTheme.walnutBorder, lineWidth: 1))
                }
            }
        }
        .padding(16)
        .analogSurface(cornerRadius: 20)
    }

    // MARK: - Studio Preferences

    private var studioPreferencesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L("STUDIO PREFERENCES", "工作室偏好设置", lang: store.language))
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundColor(EchoTheme.stoneMuted)

            // Language picker
            HStack {
                Label(L("Language & Speech Locale", "界面与语音识别语言", lang: store.language), systemImage: "globe")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(EchoTheme.creamInk)
                Spacer()
                Picker("", selection: $store.language) {
                    Text("EN").tag(AppLanguage.en)
                    Text("简体中文").tag(AppLanguage.zh)
                }
                .pickerStyle(.segmented)
                .frame(width: 146)
            }

            Divider().background(EchoTheme.walnutBorder)

            Toggle(isOn: $store.hapticsEnabled) {
                Label(L("Tactile Deck Haptics", "磁带按键触感反馈", lang: store.language), systemImage: "hand.tap.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(EchoTheme.creamInk)
            }
            .tint(EchoTheme.amber)

            Toggle(isOn: $store.soundEnabled) {
                Label(L("Analog Click Sounds", "机械卡座音效", lang: store.language), systemImage: "speaker.wave.2.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(EchoTheme.creamInk)
            }
            .tint(EchoTheme.amber)
        }
        .padding(16)
        .analogSurface(cornerRadius: 20)
    }

    // MARK: - Demo Data & Vault Reset

    private var archiveMaintenanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("VAULT MANAGEMENT", "数据管理", lang: store.language))
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundColor(EchoTheme.stoneMuted)

            if store.hasDemoEntries {
                Button {
                    showClearDemoAlert = true
                } label: {
                    HStack {
                        Label(L("Clear Pre-Seeded Demo Tapes", "清除预置示例磁带", lang: store.language), systemImage: "sparkles")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(EchoTheme.creamInk)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12))
                            .foregroundColor(EchoTheme.stoneDim)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(EchoTheme.espressoDeep))
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    store.restoreDemoData()
                } label: {
                    HStack {
                        Label(L("Restore 3 Sample Tapes", "重新加载 3 盘示例磁带", lang: store.language), systemImage: "arrow.clockwise")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(EchoTheme.sage)
                        Spacer()
                        Image(systemName: "plus.circle")
                            .foregroundColor(EchoTheme.sage)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(EchoTheme.espressoDeep))
                }
                .buttonStyle(.plain)
            }

            Button {
                showResetAlert = true
            } label: {
                HStack {
                    Label(L("Reset Entire Local Vault", "清空全部本地磁带", lang: store.language), systemImage: "trash")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(EchoTheme.coral)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(EchoTheme.coral.opacity(0.7))
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(EchoTheme.coral.opacity(0.12)))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .analogSurface(cornerRadius: 20)
    }
}
