import SwiftUI

enum EchoTab: Int, CaseIterable, Identifiable {
    case record
    case archive
    case spectrum
    case film
    case vault

    var id: Int { rawValue }

    var title: LocalizedText {
        switch self {
        case .record: return LocalizedText(en: "Record", zh: "录音")
        case .archive: return LocalizedText(en: "Tapes", zh: "档案")
        case .spectrum: return LocalizedText(en: "Spectrum", zh: "光谱")
        case .film: return LocalizedText(en: "Film", zh: "胶片")
        case .vault: return LocalizedText(en: "Vault", zh: "隐私")
        }
    }

    var sfSymbol: String {
        switch self {
        case .record: return "mic.fill"
        case .archive: return "recordingtape"
        case .spectrum: return "calendar"
        case .film: return "camera.filters"
        case .vault: return "lock.shield.fill"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: JournalStore
    @EnvironmentObject var voiceEngine: VoiceJournalEngine
    @EnvironmentObject var storeManager: StoreManager

    @State private var selectedTab: EchoTab = .record

    var body: some View {
        ZStack {
            EchoTheme.backgroundGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                topStudioHeader

                Group {
                    switch selectedTab {
                    case .record:
                        RecordDeckTabView()
                    case .archive:
                        TapeArchiveTabView { entry in
                            store.selectedFilmEntryID = entry.id
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedTab = .film
                            }
                        }
                    case .spectrum:
                        MoodSpectrumTabView { entry in
                            store.selectedFilmEntryID = entry.id
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedTab = .film
                            }
                        }
                    case .film:
                        FilmCardsTabView()
                    case .vault:
                        VaultSettingsTabView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomAnalogTabDock
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Top Studio Header with Instant EN / 中 Toggle

    private var topStudioHeader: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(EchoTheme.amberGlowGradient)
                        .frame(width: 36, height: 36)
                    Image(systemName: "recordingtape")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(store.language == .en ? "EchoTape" : "回声磁带")
                        .font(.system(size: 19, weight: .bold, design: .serif))
                        .foregroundColor(EchoTheme.creamInk)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(EchoTheme.sage)
                            .frame(width: 6, height: 6)
                        Text(L("100% On-Device Studio", "100% 离线声音日记", lang: store.language))
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(EchoTheme.stoneMuted)
                    }
                }
            }

            Spacer()

            // Instant Bilingual EN / 中 Toggle Pill
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    store.toggleLanguage()
                }
            } label: {
                HStack(spacing: 0) {
                    Text("EN")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .foregroundColor(store.language == .en ? EchoTheme.parchmentInk : EchoTheme.stoneMuted)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule().fill(store.language == .en ? EchoTheme.parchment : Color.clear)
                        )
                    Text("中")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(store.language == .zh ? EchoTheme.parchmentInk : EchoTheme.stoneMuted)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule().fill(store.language == .zh ? EchoTheme.parchment : Color.clear)
                        )
                }
                .padding(3)
                .background(Capsule().fill(EchoTheme.studioCard))
                .overlay(Capsule().stroke(EchoTheme.walnutBorder, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L("Switch Language", "切换中英文", lang: store.language))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Bottom Analog Studio Dock

    private var bottomAnalogTabDock: some View {
        HStack(spacing: 4) {
            ForEach(EchoTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    if selectedTab != tab {
                        SoundHapticsManager.shared.selectionTick()
                        withAnimation(.easeInOut(duration: 0.16)) {
                            selectedTab = tab
                        }
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.sfSymbol)
                            .font(.system(size: 17, weight: isSelected ? .bold : .medium))
                            .foregroundColor(isSelected ? EchoTheme.amber : EchoTheme.stoneMuted)
                        Text(tab.title.value(store.language))
                            .font(.system(size: 10.5, weight: isSelected ? .bold : .medium))
                            .foregroundColor(isSelected ? EchoTheme.creamInk : EchoTheme.stoneDim)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(isSelected ? EchoTheme.amber.opacity(0.15) : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(
            EchoTheme.espressoDeep
                .overlay(
                    Rectangle()
                        .fill(EchoTheme.walnutBorder.opacity(0.8))
                        .frame(height: 1),
                    alignment: .top
                )
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
