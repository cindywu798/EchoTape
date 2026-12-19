import SwiftUI

struct RecordDeckTabView: View {
    @EnvironmentObject var store: JournalStore
    @EnvironmentObject var voiceEngine: VoiceJournalEngine

    @State private var draftTitle: String = ""
    @State private var moodOverride: TapeMood? = nil
    @State private var savedToastText: String? = nil
    @State private var showQuickSamples: Bool = false
    @FocusState private var isTranscriptFocused: Bool

    private var currentAnalysis: MoodAnalysisResult {
        MoodAnalyzer.analyze(text: voiceEngine.liveTranscript, language: store.language)
    }

    private var effectiveMood: TapeMood {
        moodOverride ?? currentAnalysis.mood
    }

    private var hasDraftContent: Bool {
        !voiceEngine.liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || voiceEngine.lastRecordedFileName != nil
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                dailyPromptCard

                AnalogCassetteDeckView(
                    mood: effectiveMood,
                    isRecording: voiceEngine.isRecording,
                    elapsedSeconds: voiceEngine.isRecording ? voiceEngine.elapsedSeconds : voiceEngine.lastRecordedDuration,
                    levels: voiceEngine.audioLevels,
                    language: store.language,
                    isOnDeviceSpeech: voiceEngine.isOnDeviceRecognitionActive
                )

                transportControlBar

                if let notice = voiceEngine.statusNotice {
                    HStack(spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(EchoTheme.amber)
                        Text(notice.value(store.language))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundColor(EchoTheme.creamInk.opacity(0.9))
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(EchoTheme.amber.opacity(0.14))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(EchoTheme.amber.opacity(0.45), lineWidth: 1)
                    )
                }

                transcriptAndAnalysisCard

                if let toast = savedToastText {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(EchoTheme.sage)
                        Text(toast)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(EchoTheme.creamInk)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(Capsule().fill(EchoTheme.sage.opacity(0.24)))
                    .overlay(Capsule().stroke(EchoTheme.sage.opacity(0.7), lineWidth: 1))
                }

                Spacer(minLength: 28)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .onTapGesture {
            isTranscriptFocused = false
        }
    }

    // MARK: - Daily Soul Prompt Card

    private var dailyPromptCard: some View {
        let prompt = store.currentPrompt
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11, weight: .bold))
                    Text(prompt.category.value(store.language))
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .tracking(1.0)
                }
                .foregroundColor(EchoTheme.amber)

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        store.rotatePrompt()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                        Text(L("Next Prompt", "换一题", lang: store.language))
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundColor(EchoTheme.stoneMuted)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(EchoTheme.studioCardElevated))
                }
                .buttonStyle(.plain)
            }

            Text(prompt.text.value(store.language))
                .font(.system(size: 15.5, weight: .semibold, design: .serif))
                .foregroundColor(EchoTheme.creamInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .analogSurface(cornerRadius: 18)
    }

    // MARK: - Analog Studio Transport Controls

    private var transportControlBar: some View {
        HStack(spacing: 14) {
            // Quick Note / Sample Starter
            Button {
                SoundHapticsManager.shared.deckClick(heavy: false)
                showQuickSamples.toggle()
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "text.quote")
                        .font(.system(size: 16, weight: .semibold))
                    Text(L("Quick Seed", "灵感示例", lang: store.language))
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundColor(EchoTheme.creamInk.opacity(0.9))
                .frame(width: 74, height: 60)
                .analogSurface(cornerRadius: 16)
            }
            .buttonStyle(.plain)

            // Primary 1-Tap Record / Stop Button
            Button {
                isTranscriptFocused = false
                if voiceEngine.isRecording {
                    SoundHapticsManager.shared.deckClick(heavy: true)
                    voiceEngine.stopRecording(language: store.language)
                } else {
                    SoundHapticsManager.shared.deckClick(heavy: true)
                    voiceEngine.startRecording(language: store.language)
                }
            } label: {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.22))
                            .frame(width: 34, height: 34)
                        Image(systemName: voiceEngine.isRecording ? "stop.fill" : "mic.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(voiceEngine.isRecording
                             ? L("Stop Tape", "停止录音", lang: store.language)
                             : L("Record Voice", "一键录音", lang: store.language))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                        Text(voiceEngine.isRecording
                             ? L("Tap to finish & analyze", "点击结束并本地分析", lang: store.language)
                             : L("30–60s private dump", "30–60秒离线语音倾诉", lang: store.language))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(Color.white.opacity(0.86))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 60)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(voiceEngine.isRecording ? EchoTheme.coral : EchoTheme.amber)
                )
                .shadow(
                    color: (voiceEngine.isRecording ? EchoTheme.coral : EchoTheme.amber).opacity(0.45),
                    radius: 10,
                    x: 0,
                    y: 4
                )
            }
            .buttonStyle(.plain)

            // Clear Draft
            Button {
                SoundHapticsManager.shared.deckClick(heavy: false)
                voiceEngine.resetDraftRecording(discardAudioFile: true)
                draftTitle = ""
                moodOverride = nil
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "eraser.fill")
                        .font(.system(size: 16, weight: .semibold))
                    Text(L("Clear", "清空", lang: store.language))
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundColor(hasDraftContent ? EchoTheme.creamInk.opacity(0.9) : EchoTheme.stoneDim)
                .frame(width: 66, height: 60)
                .analogSurface(cornerRadius: 16)
            }
            .buttonStyle(.plain)
            .disabled(!hasDraftContent && !voiceEngine.isRecording)
        }
    }

    // MARK: - Live Transcript, Mood Override & Save Card

    private var transcriptAndAnalysisCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            if showQuickSamples {
                quickSampleDrawer
            }

            // Header
            HStack {
                Label(
                    L("Live Transcript & Manual Note", "实时转写 / 手动输入", lang: store.language),
                    systemImage: "waveform"
                )
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(EchoTheme.stoneMuted)

                Spacer()

                if voiceEngine.lastRecordedFileName != nil {
                    Text(L("M4A Ready", "音频已录制", lang: store.language))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(EchoTheme.sage)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(EchoTheme.sage.opacity(0.18)))
                }
            }

            // Optional title input
            TextField(
                L("Tape title (optional — auto-titled if blank)", "磁带标题（选填，留空将自动命名）", lang: store.language),
                text: $draftTitle
            )
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(EchoTheme.creamInk)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(EchoTheme.espressoDeep)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(EchoTheme.walnutBorder, lineWidth: 1)
            )

            // Editable transcript box
            ZStack(alignment: .topLeading) {
                if voiceEngine.liveTranscript.isEmpty {
                    Text(L(
                        "Tap Record Voice above to transcribe live on-device, or type your reflection right here...",
                        "点击上方「一键录音」开启本地语音转写，或直接在此输入此刻的心情...",
                        lang: store.language
                    ))
                    .font(.system(size: 14))
                    .foregroundColor(EchoTheme.stoneDim)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .allowsHitTesting(false)
                }

                TextEditor(text: $voiceEngine.liveTranscript)
                    .focused($isTranscriptFocused)
                    .scrollContentBackground(.hidden)
                    .font(.system(size: 14.5))
                    .foregroundColor(EchoTheme.creamInk)
                    .frame(minHeight: 96, maxHeight: 160)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
            }
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(EchoTheme.espressoDeep)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isTranscriptFocused ? EchoTheme.amber : EchoTheme.walnutBorder, lineWidth: 1)
            )

            // On-device NaturalLanguage analysis preview
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(L("Mood Detection (Tap to Override)", "本地情绪识别（可手动调整）", lang: store.language))
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(EchoTheme.stoneMuted)
                    Spacer()
                    if moodOverride != nil {
                        Button(L("Auto", "自动", lang: store.language)) {
                            moodOverride = nil
                            SoundHapticsManager.shared.selectionTick()
                        }
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(EchoTheme.amber)
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(TapeMood.allCases) { mood in
                            let selected = effectiveMood == mood
                            Button {
                                moodOverride = mood
                                SoundHapticsManager.shared.selectionTick()
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: mood.sfSymbol)
                                        .font(.system(size: 11, weight: .bold))
                                    Text(mood.title.value(store.language))
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                .foregroundColor(selected ? .white : EchoTheme.creamInk.opacity(0.82))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(selected ? mood.accentColor : EchoTheme.studioCardElevated)
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(selected ? mood.accentColor : EchoTheme.walnutBorder, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Extracted tags + local reflection
                if !voiceEngine.liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    HStack(spacing: 6) {
                        ForEach(currentAnalysis.tags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(effectiveMood.accentColor)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(effectiveMood.softBackground))
                        }
                    }

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "quote.opening")
                            .font(.system(size: 11))
                            .foregroundColor(EchoTheme.amber)
                            .padding(.top, 2)
                        Text(MoodAnalyzer.compassionateReflection(
                            for: effectiveMood,
                            topTag: currentAnalysis.tags.first,
                            language: store.language
                        ))
                        .font(.system(size: 12.5, weight: .medium, design: .serif))
                        .foregroundColor(EchoTheme.creamInk.opacity(0.88))
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(EchoTheme.espressoDeep.opacity(0.85))
                    )
                }
            }

            // Save to Cassette Tape CTA
            Button(action: saveCurrentTape) {
                HStack(spacing: 8) {
                    Image(systemName: "recordingtape")
                        .font(.system(size: 16, weight: .bold))
                    Text(L("Save to Cassette Tape", "封存为回声磁带", lang: store.language))
                        .font(.system(size: 15.5, weight: .bold))
                }
                .foregroundColor(hasDraftContent ? EchoTheme.parchmentInk : EchoTheme.stoneDim)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(hasDraftContent ? EchoTheme.parchment : EchoTheme.studioCardElevated)
                )
            }
            .buttonStyle(.plain)
            .disabled(!hasDraftContent || voiceEngine.isRecording)
        }
        .padding(16)
        .analogSurface(cornerRadius: 20)
    }

    private var quickSampleDrawer: some View {
        let samples: [(label: LocalizedText, body: LocalizedText)] = [
            (
                LocalizedText(en: "Sunset Gratitude", zh: "落日微光"),
                LocalizedText(
                    en: "Finished work right before golden hour and took a slow walk by the park. My mind finally quieted down and I felt deeply grateful for simple evenings.",
                    zh: "赶在日落前合上电脑去公园慢走了一圈，橘色晚霞照在树梢，心忽然彻底静下来，很感恩这样平凡温柔的傍晚。"
                )
            ),
            (
                LocalizedText(en: "Creative Spark", zh: "灵感涌动"),
                LocalizedText(
                    en: "Had an unexpected creative breakthrough over morning matcha! Sketched three bold ideas and felt genuine energy and momentum returning.",
                    zh: "早晨喝抹茶时忽然有了意外的灵感突破！一口气画了三版草图，久违的热忱和专注行动力又回来了。"
                )
            ),
            (
                LocalizedText(en: "Unloading Stress", zh: "雨天卸压"),
                LocalizedText(
                    en: "Today felt a bit heavy and overwhelming with back-to-back tasks. Putting it onto tape so I can breathe, let go of the noise, and rest kindly tonight.",
                    zh: "今天连续的待办让人有点疲惫和紧绷，把这些沉重的念头录进磁带放下来，今晚允许自己好好休息、不再内耗。"
                )
            )
        ]

        return VStack(alignment: .leading, spacing: 8) {
            Text(L("Tap a sample voice note to test on-device analysis:", "点选一段示例随笔，立即体验本地情绪与标签分析：", lang: store.language))
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(EchoTheme.stoneMuted)

            HStack(spacing: 8) {
                ForEach(0..<samples.count, id: \.self) { idx in
                    Button {
                        voiceEngine.liveTranscript = samples[idx].body.value(store.language)
                        moodOverride = nil
                        showQuickSamples = false
                        SoundHapticsManager.shared.selectionTick()
                    } label: {
                        Text(samples[idx].label.value(store.language))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(EchoTheme.creamInk)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(EchoTheme.studioCardElevated))
                            .overlay(Capsule().stroke(EchoTheme.amber.opacity(0.45), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(EchoTheme.espressoDeep)
        )
    }

    private func saveCurrentTape() {
        isTranscriptFocused = false
        let rawText = voiceEngine.liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalTranscript = rawText.isEmpty
            ? L("Voice memo recorded privately on-device.", "本地私密录制的原声磁带。", lang: store.language)
            : rawText

        let analysis = MoodAnalyzer.analyze(text: finalTranscript, language: store.language)
        let chosenMood = moodOverride ?? analysis.mood
        let reflection = MoodAnalyzer.compassionateReflection(
            for: chosenMood,
            topTag: analysis.tags.first,
            language: store.language
        )
        let titleToSave = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? analysis.suggestedTitle
            : draftTitle

        let duration = voiceEngine.lastRecordedDuration > 0
            ? voiceEngine.lastRecordedDuration
            : max(18.0, Double(max(12, finalTranscript.count / 5)))

        let saved = store.addEntry(
            title: titleToSave,
            transcript: finalTranscript,
            mood: chosenMood,
            sentimentScore: analysis.sentimentScore,
            tags: analysis.tags,
            reflection: reflection,
            durationSeconds: duration,
            audioFileName: voiceEngine.lastRecordedFileName,
            waveformSamples: voiceEngine.lastWaveformSnapshot,
            promptUsed: store.currentPrompt.text.value(store.language)
        )

        voiceEngine.resetDraftRecording(discardAudioFile: false)
        draftTitle = ""
        moodOverride = nil

        withAnimation {
            savedToastText = L(
                "Saved \(saved.tapeCatalogCode) to Tape Archive",
                "已封存 \(saved.tapeCatalogCode) 至磁带档案",
                lang: store.language
            )
        }

        Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            await MainActor.run {
                withAnimation {
                    savedToastText = nil
                }
            }
        }
    }
}
