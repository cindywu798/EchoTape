import SwiftUI

struct TapeArchiveTabView: View {
    @EnvironmentObject var store: JournalStore
    @EnvironmentObject var voiceEngine: VoiceJournalEngine
    let onOpenInFilmStudio: (JournalEntry) -> Void

    @State private var searchText: String = ""
    @State private var selectedMoodFilter: TapeMood? = nil
    @State private var favoritesOnly: Bool = false
    @State private var activeDetailEntry: JournalEntry? = nil

    private var filteredEntries: [JournalEntry] {
        store.entries.filter { entry in
            if favoritesOnly && !entry.isFavorite {
                return false
            }
            if let moodFilter = selectedMoodFilter, entry.mood != moodFilter {
                return false
            }
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if query.isEmpty { return true }
            return entry.title.lowercased().contains(query)
                || entry.transcript.lowercased().contains(query)
                || entry.reflection.lowercased().contains(query)
                || entry.tags.contains { $0.lowercased().contains(query) }
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                // Search bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(EchoTheme.stoneMuted)
                    TextField(
                        L("Search transcripts, themes, titles...", "搜索转写文字、关键词或标题...", lang: store.language),
                        text: $searchText
                    )
                    .font(.system(size: 14))
                    .foregroundColor(EchoTheme.creamInk)

                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(EchoTheme.stoneDim)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .analogSurface(cornerRadius: 14)

                // Mood & Favorites filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip(
                            title: L("All (\(store.entries.count))", "全部 (\(store.entries.count))", lang: store.language),
                            icon: "recordingtape",
                            isSelected: selectedMoodFilter == nil && !favoritesOnly,
                            accent: EchoTheme.amber
                        ) {
                            selectedMoodFilter = nil
                            favoritesOnly = false
                        }

                        filterChip(
                            title: L("Saved", "收藏", lang: store.language),
                            icon: "heart.fill",
                            isSelected: favoritesOnly,
                            accent: EchoTheme.coral
                        ) {
                            favoritesOnly.toggle()
                        }

                        ForEach(TapeMood.allCases) { mood in
                            filterChip(
                                title: mood.title.value(store.language),
                                icon: mood.sfSymbol,
                                isSelected: selectedMoodFilter == mood,
                                accent: mood.accentColor
                            ) {
                                selectedMoodFilter = (selectedMoodFilter == mood) ? nil : mood
                            }
                        }
                    }
                }

                // Cassette Shelf
                if filteredEntries.isEmpty {
                    emptyArchiveView
                } else {
                    LazyVStack(spacing: 14) {
                        ForEach(filteredEntries) { entry in
                            let playingThis = voiceEngine.playingEntryID == entry.id && voiceEngine.isPlaying
                            VintageCassetteCardView(
                                entry: entry,
                                language: store.language,
                                isCurrentlyPlaying: playingThis,
                                playbackProgress: voiceEngine.playingEntryID == entry.id ? voiceEngine.playbackProgress : 0.0,
                                onTogglePlay: {
                                    SoundHapticsManager.shared.deckClick(heavy: false)
                                    voiceEngine.togglePlayback(for: entry)
                                },
                                onToggleFavorite: {
                                    store.toggleFavorite(entry.id)
                                },
                                onOpenDetail: {
                                    activeDetailEntry = entry
                                }
                            )
                        }
                    }
                }

                Spacer(minLength: 28)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .sheet(item: $activeDetailEntry) { entry in
            TapeDetailSheetView(
                entry: entry,
                onSave: { updated in
                    store.updateEntry(updated)
                    activeDetailEntry = nil
                },
                onDelete: { target in
                    store.deleteEntry(target, voiceEngine: voiceEngine)
                    activeDetailEntry = nil
                },
                onCreateFilmCard: { target in
                    activeDetailEntry = nil
                    onOpenInFilmStudio(target)
                }
            )
            .environmentObject(store)
            .environmentObject(voiceEngine)
        }
    }

    private func filterChip(
        title: String,
        icon: String,
        isSelected: Bool,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            SoundHapticsManager.shared.selectionTick()
            action()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(isSelected ? .white : EchoTheme.creamInk.opacity(0.85))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(isSelected ? accent : EchoTheme.studioCard))
            .overlay(Capsule().stroke(isSelected ? accent : EchoTheme.walnutBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var emptyArchiveView: some View {
        VStack(spacing: 12) {
            Image(systemName: "recordingtape")
                .font(.system(size: 38))
                .foregroundColor(EchoTheme.stoneDim)
            Text(L("No matching tapes on this shelf", "这一架上还没有匹配的磁带", lang: store.language))
                .font(.system(size: 16, weight: .bold, design: .serif))
                .foregroundColor(EchoTheme.creamInk)
            Text(L("Try clearing filters or record a new voice echo on the Record Deck.", "尝试清除筛选条件，或前往录音卡座录下一段新回声。", lang: store.language))
                .font(.system(size: 13))
                .foregroundColor(EchoTheme.stoneMuted)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
        .analogSurface(cornerRadius: 20)
    }
}

// MARK: - Full Cassette Detail & Editor Sheet

struct TapeDetailSheetView: View {
    @EnvironmentObject var store: JournalStore
    @EnvironmentObject var voiceEngine: VoiceJournalEngine
    @Environment(\.dismiss) private var dismiss

    @State private var editedEntry: JournalEntry
    @State private var showDeleteConfirm: Bool = false

    let onSave: (JournalEntry) -> Void
    let onDelete: (JournalEntry) -> Void
    let onCreateFilmCard: (JournalEntry) -> Void

    init(
        entry: JournalEntry,
        onSave: @escaping (JournalEntry) -> Void,
        onDelete: @escaping (JournalEntry) -> Void,
        onCreateFilmCard: @escaping (JournalEntry) -> Void
    ) {
        _editedEntry = State(initialValue: entry)
        self.onSave = onSave
        self.onDelete = onDelete
        self.onCreateFilmCard = onCreateFilmCard
    }

    var body: some View {
        NavigationStack {
            ZStack {
                EchoTheme.backgroundGradient.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        // Audio Playback Banner
                        playbackCard

                        // Title
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L("TAPE TITLE", "磁带标题", lang: store.language))
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundColor(EchoTheme.stoneMuted)
                            TextField("", text: $editedEntry.title)
                                .font(.system(size: 17, weight: .bold, design: .serif))
                                .foregroundColor(EchoTheme.creamInk)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(EchoTheme.espressoDeep))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(EchoTheme.walnutBorder, lineWidth: 1))
                        }

                        // Mood Picker
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(L("MOOD COLOR", "情绪色调", lang: store.language))
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundColor(EchoTheme.stoneMuted)
                                Spacer()
                                Button {
                                    let res = MoodAnalyzer.analyze(text: editedEntry.transcript, language: store.language)
                                    editedEntry.mood = res.mood
                                    editedEntry.tags = res.tags
                                    editedEntry.sentimentScore = res.sentimentScore
                                    editedEntry.reflection = res.reflection
                                    SoundHapticsManager.shared.notifySuccess()
                                } label: {
                                    Label(L("Re-Analyze On-Device", "重新本地分析", lang: store.language), systemImage: "sparkles")
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundColor(EchoTheme.amber)
                                }
                                .buttonStyle(.plain)
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(TapeMood.allCases) { mood in
                                        let active = editedEntry.mood == mood
                                        Button {
                                            editedEntry.mood = mood
                                            SoundHapticsManager.shared.selectionTick()
                                        } label: {
                                            HStack(spacing: 5) {
                                                Image(systemName: mood.sfSymbol)
                                                    .font(.system(size: 11))
                                                Text(mood.title.value(store.language))
                                                    .font(.system(size: 12, weight: .semibold))
                                            }
                                            .foregroundColor(active ? .white : EchoTheme.creamInk.opacity(0.85))
                                            .padding(.horizontal, 11)
                                            .padding(.vertical, 7)
                                            .background(Capsule().fill(active ? mood.accentColor : EchoTheme.studioCard))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        // Transcript Editor
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L("TRANSCRIPT", "语音转写内容", lang: store.language))
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundColor(EchoTheme.stoneMuted)
                            TextEditor(text: $editedEntry.transcript)
                                .scrollContentBackground(.hidden)
                                .font(.system(size: 15))
                                .foregroundColor(EchoTheme.creamInk)
                                .frame(minHeight: 130)
                                .padding(10)
                                .background(RoundedRectangle(cornerRadius: 14).fill(EchoTheme.espressoDeep))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(EchoTheme.walnutBorder, lineWidth: 1))
                        }

                        // Local reflection + tags
                        VStack(alignment: .leading, spacing: 10) {
                            Text(L("LOCAL REFLECTION", "本地温暖回响", lang: store.language))
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundColor(EchoTheme.amber)
                            Text(editedEntry.reflection)
                                .font(.system(size: 14, weight: .medium, design: .serif))
                                .foregroundColor(EchoTheme.creamInk.opacity(0.92))

                            HStack(spacing: 6) {
                                ForEach(editedEntry.tags, id: \.self) { tag in
                                    Text("#\(tag)")
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundColor(editedEntry.mood.accentColor)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Capsule().fill(editedEntry.mood.softBackground))
                                }
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .analogSurface(cornerRadius: 16)

                        // Actions
                        HStack(spacing: 12) {
                            Button {
                                onCreateFilmCard(editedEntry)
                            } label: {
                                Label(L("Open in Film Studio", "制作胶片日签", lang: store.language), systemImage: "camera.filters")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(EchoTheme.parchmentInk)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(EchoTheme.parchment))
                            }
                            .buttonStyle(.plain)

                            Button {
                                showDeleteConfirm = true
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(EchoTheme.coral)
                                    .frame(width: 50, height: 46)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(EchoTheme.coral.opacity(0.16)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle(editedEntry.tapeCatalogCode)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Close", "关闭", lang: store.language)) {
                        dismiss()
                    }
                    .foregroundColor(EchoTheme.stoneMuted)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Save", "保存", lang: store.language)) {
                        onSave(editedEntry)
                    }
                    .fontWeight(.bold)
                    .foregroundColor(EchoTheme.amber)
                }
            }
            .alert(
                L("Delete this cassette tape?", "删除这盘磁带？", lang: store.language),
                isPresented: $showDeleteConfirm
            ) {
                Button(L("Cancel", "取消", lang: store.language), role: .cancel) {}
                Button(L("Delete", "删除", lang: store.language), role: .destructive) {
                    onDelete(editedEntry)
                }
            } message: {
                Text(L("Its local audio clip and transcript will be permanently removed from this iPhone.", "本地音频与文字记录将从此设备永久删除。", lang: store.language))
            }
        }
        .preferredColorScheme(.dark)
    }

    private var playbackCard: some View {
        let isPlayingThis = voiceEngine.playingEntryID == editedEntry.id && voiceEngine.isPlaying
        let progress = voiceEngine.playingEntryID == editedEntry.id ? voiceEngine.playbackProgress : 0.0

        return HStack(spacing: 12) {
            Button {
                SoundHapticsManager.shared.deckClick(heavy: false)
                voiceEngine.togglePlayback(for: editedEntry)
            } label: {
                ZStack {
                    Circle()
                        .fill(editedEntry.mood.accentColor)
                        .frame(width: 44, height: 44)
                    Image(systemName: isPlayingThis ? "pause.fill" : "play.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(editedEntry.hasAudioClip
                         ? L("Local M4A Voice Recording", "本地原声录音", lang: store.language)
                         : L("Analog Tape Preview", "磁带质感预览", lang: store.language))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(EchoTheme.creamInk)
                    Spacer()
                    Text(editedEntry.formattedDuration)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(EchoTheme.stoneMuted)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(EchoTheme.espressoDeep)
                            .frame(height: 6)
                        Capsule()
                            .fill(editedEntry.mood.accentColor)
                            .frame(width: max(6, geo.size.width * CGFloat(progress)), height: 6)
                    }
                }
                .frame(height: 6)
            }

            TapeReelView(
                accentColor: editedEntry.mood.accentColor,
                isSpinning: isPlayingThis,
                tapeFullness: 0.7,
                diameter: 36,
                speedMultiplier: 1.15
            )
        }
        .padding(14)
        .analogSurface(cornerRadius: 18, highlight: editedEntry.mood.accentColor.opacity(0.55))
    }
}
