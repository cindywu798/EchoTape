import Combine
import Foundation

@MainActor
final class JournalStore: ObservableObject {
    @Published var entries: [JournalEntry] = []
    @Published var language: AppLanguage = .en {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Keys.language)
        }
    }
    @Published var hapticsEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: Keys.haptics)
            SoundHapticsManager.shared.hapticsEnabled = hapticsEnabled
        }
    }
    @Published var soundEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: Keys.sound)
            SoundHapticsManager.shared.soundEnabled = soundEnabled
        }
    }
    @Published var currentPromptIndex: Int = 0
    @Published var selectedFilmEntryID: UUID? = nil

    private enum Keys {
        static let language = "echotape.language"
        static let haptics = "echotape.hapticsEnabled"
        static let sound = "echotape.soundEnabled"
        static let hasSeeded = "echotape.hasSeededDemoV1"
    }

    private var journalFileURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("echotape_journal.json")
    }

    init() {
        loadPreferences()
        loadEntries()
    }

    private func loadPreferences() {
        let defaults = UserDefaults.standard
        if let rawLang = defaults.string(forKey: Keys.language),
           let parsed = AppLanguage(rawValue: rawLang) {
            language = parsed
        } else {
            let preferred = Locale.preferredLanguages.first ?? "en"
            language = preferred.lowercased().hasPrefix("zh") ? .zh : .en
        }

        if defaults.object(forKey: Keys.haptics) != nil {
            hapticsEnabled = defaults.bool(forKey: Keys.haptics)
        }
        if defaults.object(forKey: Keys.sound) != nil {
            soundEnabled = defaults.bool(forKey: Keys.sound)
        }

        SoundHapticsManager.shared.hapticsEnabled = hapticsEnabled
        SoundHapticsManager.shared.soundEnabled = soundEnabled

        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        currentPromptIndex = dayOfYear % max(1, DailyPrompt.curated.count)
    }

    private func loadEntries() {
        let defaults = UserDefaults.standard
        if FileManager.default.fileExists(atPath: journalFileURL.path),
           let data = try? Data(contentsOf: journalFileURL) {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            if let decoded = try? decoder.decode([JournalEntry].self, from: data) {
                entries = decoded.sorted { $0.createdAt > $1.createdAt }
                selectedFilmEntryID = entries.first?.id
                return
            }
        }

        if !defaults.bool(forKey: Keys.hasSeeded) {
            entries = JournalEntry.makeSampleEntries()
            defaults.set(true, forKey: Keys.hasSeeded)
            saveEntries()
            selectedFilmEntryID = entries.first?.id
        }
    }

    func saveEntries() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(entries) {
            try? data.write(to: journalFileURL, options: [.atomic])
        }
    }

    var currentPrompt: DailyPrompt {
        let list = DailyPrompt.curated
        guard !list.isEmpty else {
            return DailyPrompt(
                id: "fallback",
                text: LocalizedText(en: "What stayed with you today?", zh: "今天有什么念头留在了心里？"),
                category: LocalizedText(en: "ECHO", zh: "回声")
            )
        }
        return list[currentPromptIndex % list.count]
    }

    func rotatePrompt() {
        currentPromptIndex = (currentPromptIndex + 1) % max(1, DailyPrompt.curated.count)
        SoundHapticsManager.shared.selectionTick()
    }

    func toggleLanguage() {
        language = language.toggled
        SoundHapticsManager.shared.deckClick(heavy: false)
    }

    @discardableResult
    func addEntry(
        title: String,
        transcript: String,
        mood: TapeMood,
        sentimentScore: Double,
        tags: [String],
        reflection: String,
        durationSeconds: Double,
        audioFileName: String?,
        waveformSamples: [Double],
        promptUsed: String?
    ) -> JournalEntry {
        let nextNum = (entries.map { $0.tapeNumber }.max() ?? 0) + 1
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = JournalEntry(
            id: UUID(),
            createdAt: Date(),
            title: cleanTitle.isEmpty ? L("Untitled Tape", "未命名磁带", lang: language) : cleanTitle,
            transcript: transcript.trimmingCharacters(in: .whitespacesAndNewlines),
            mood: mood,
            sentimentScore: sentimentScore,
            tags: tags.isEmpty ? [mood.title.value(language)] : Array(tags.prefix(3)),
            reflection: reflection,
            durationSeconds: max(5.0, durationSeconds),
            audioFileName: audioFileName,
            waveformSamples: waveformSamples.isEmpty ? JournalEntry.generateWaveform(seed: nextNum) : waveformSamples,
            promptUsed: promptUsed,
            isFavorite: false,
            tapeNumber: nextNum,
            isDemoSeed: false,
            language: language
        )
        entries.insert(entry, at: 0)
        selectedFilmEntryID = entry.id
        saveEntries()
        SoundHapticsManager.shared.notifySuccess()
        return entry
    }

    func updateEntry(_ updated: JournalEntry) {
        guard let idx = entries.firstIndex(where: { $0.id == updated.id }) else { return }
        entries[idx] = updated
        saveEntries()
    }

    func deleteEntry(_ entry: JournalEntry, voiceEngine: VoiceJournalEngine) {
        if voiceEngine.playingEntryID == entry.id {
            voiceEngine.stopPlayback()
        }
        voiceEngine.deleteAudioFile(named: entry.audioFileName)
        entries.removeAll { $0.id == entry.id }
        if selectedFilmEntryID == entry.id {
            selectedFilmEntryID = entries.first?.id
        }
        saveEntries()
        SoundHapticsManager.shared.deckClick(heavy: false)
    }

    func toggleFavorite(_ id: UUID) {
        guard let idx = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[idx].isFavorite.toggle()
        saveEntries()
        SoundHapticsManager.shared.selectionTick()
    }

    func clearDemoData(voiceEngine: VoiceJournalEngine) {
        let demoIDs = Set(entries.filter { $0.isDemoSeed }.map { $0.id })
        if let playing = voiceEngine.playingEntryID, demoIDs.contains(playing) {
            voiceEngine.stopPlayback()
        }
        entries.removeAll { $0.isDemoSeed }
        selectedFilmEntryID = entries.first?.id
        saveEntries()
        SoundHapticsManager.shared.deckClick(heavy: true)
    }

    func restoreDemoData() {
        let existingDemoCount = entries.filter { $0.isDemoSeed }.count
        if existingDemoCount == 0 {
            let samples = JournalEntry.makeSampleEntries()
            entries.append(contentsOf: samples)
            entries.sort { $0.createdAt > $1.createdAt }
            selectedFilmEntryID = entries.first?.id
            saveEntries()
            SoundHapticsManager.shared.notifySuccess()
        }
    }

    func resetVault(voiceEngine: VoiceJournalEngine) {
        voiceEngine.stopPlayback()
        for entry in entries {
            voiceEngine.deleteAudioFile(named: entry.audioFileName)
        }
        entries.removeAll()
        selectedFilmEntryID = nil
        saveEntries()
        SoundHapticsManager.shared.notifySoftWarning()
    }

    // MARK: - Analytics & Spectrum Helpers

    var hasDemoEntries: Bool {
        entries.contains { $0.isDemoSeed }
    }

    var totalRecordedMinutes: Int {
        let totalSecs = entries.reduce(0.0) { $0 + $1.durationSeconds }
        return max(0, Int((totalSecs / 60.0).rounded()))
    }

    var moodCounts: [(mood: TapeMood, count: Int)] {
        TapeMood.allCases.map { mood in
            (mood, entries.filter { $0.mood == mood }.count)
        }
        .sorted { lhs, rhs in
            if lhs.count == rhs.count { return lhs.mood.rawValue < rhs.mood.rawValue }
            return lhs.count > rhs.count
        }
    }

    func topThemes(limit: Int = 12) -> [(tag: String, count: Int)] {
        var freq: [String: Int] = [:]
        for entry in entries {
            for tag in entry.tags {
                freq[tag, default: 0] += 1
            }
        }
        return freq.sorted {
            if $0.value == $1.value { return $0.key < $1.key }
            return $0.value > $1.value
        }
        .prefix(limit)
        .map { ($0.key, $0.value) }
    }

    var insights: [MoodInsight] {
        MoodAnalyzer.buildInsights(from: entries)
    }

    func entries(on day: Date) -> [JournalEntry] {
        let cal = Calendar.current
        return entries.filter { cal.isDate($0.createdAt, inSameDayAs: day) }
    }

    func primaryMood(on day: Date) -> TapeMood? {
        entries(on: day).first?.mood
    }

    // MARK: - Local Export (Markdown & JSON)

    func exportMarkdown() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        var lines: [String] = [
            "# EchoTape · 回声磁带 — Local Voice Journal Archive",
            "",
            "> Exported 100% locally on-device • \(entries.count) tapes",
            ""
        ]

        for entry in entries {
            lines.append("## \(entry.tapeCatalogCode) — \(entry.title)")
            lines.append("- **Date**: \(formatter.string(from: entry.createdAt))")
            lines.append("- **Mood**: \(entry.mood.title.en) / \(entry.mood.title.zh)")
            lines.append("- **Duration**: \(entry.formattedDuration)")
            lines.append("- **Themes**: \(entry.tags.map { "#\($0)" }.joined(separator: " "))")
            lines.append("")
            lines.append(entry.transcript)
            lines.append("")
            lines.append("> _Local Reflection_: \(entry.reflection)")
            lines.append("")
            lines.append("---")
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    func exportJSON() -> String {
        let payload = TapeExportPayload(
            app: "EchoTape (com.cindy.EchoTape)",
            exportedAt: Date(),
            privacyNote: "100% On-Device Export — 0 KB uploaded to external servers.",
            entryCount: entries.count,
            entries: entries
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(payload),
           let str = String(data: data, encoding: .utf8) {
            return str
        }
        return "{}"
    }

    func journalJSONStorageBytes() -> Int64 {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: journalFileURL.path),
              let size = attrs[.size] as? NSNumber else {
            return 0
        }
        return size.int64Value
    }
}
