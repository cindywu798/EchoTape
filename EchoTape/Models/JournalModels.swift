import Foundation

struct JournalEntry: Identifiable, Codable, Equatable {
    let id: UUID
    var createdAt: Date
    var title: String
    var transcript: String
    var mood: TapeMood
    var sentimentScore: Double
    var tags: [String]
    var reflection: String
    var durationSeconds: Double
    var audioFileName: String?
    var waveformSamples: [Double]
    var promptUsed: String?
    var isFavorite: Bool
    var tapeNumber: Int
    var isDemoSeed: Bool
    var language: AppLanguage

    var formattedDuration: String {
        let total = max(0, Int(durationSeconds.rounded()))
        let mins = total / 60
        let secs = total % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    var tapeCatalogCode: String {
        String(format: "SIDE A • #%02d", tapeNumber)
    }

    var hasAudioClip: Bool {
        guard let name = audioFileName, !name.isEmpty else { return false }
        return true
    }

    static func generateWaveform(seed: Int, count: Int = 34) -> [Double] {
        var result: [Double] = []
        result.reserveCapacity(count)
        for idx in 0..<count {
            let x = Double(idx + 1) * 0.48 + Double(seed) * 1.13
            let waveA = abs(sin(x))
            let waveB = abs(cos(x * 0.63 + Double(seed) * 0.37))
            let combined = 0.18 + (waveA * 0.55 + waveB * 0.27)
            result.append(min(1.0, max(0.14, combined)))
        }
        return result
    }

    static func makeSampleEntries(referenceDate: Date = Date()) -> [JournalEntry] {
        let calendar = Calendar.current
        let today = calendar.date(bySettingHour: 20, minute: 42, second: 0, of: referenceDate) ?? referenceDate
        let twoDaysAgoBase = calendar.date(byAdding: .day, value: -2, to: referenceDate) ?? referenceDate
        let twoDaysAgo = calendar.date(bySettingHour: 18, minute: 15, second: 0, of: twoDaysAgoBase) ?? twoDaysAgoBase
        let fiveDaysAgoBase = calendar.date(byAdding: .day, value: -5, to: referenceDate) ?? referenceDate
        let fiveDaysAgo = calendar.date(bySettingHour: 22, minute: 10, second: 0, of: fiveDaysAgoBase) ?? fiveDaysAgoBase

        let entry1 = JournalEntry(
            id: UUID(),
            createdAt: today,
            title: "Golden Hour Coffee & Quiet Focus",
            transcript: "Walked home through the amber sunset after finishing the studio sketches. The air felt crisp, my shoulders finally dropped, and a slow pour-over coffee reminded me that quiet progress still counts as magic.",
            mood: .radiant,
            sentimentScore: 0.76,
            tags: ["Sunset Walk", "Creative Flow", "Gratitude"],
            reflection: "You noticed warmth in the unhurried details—carry that steady glow into tomorrow.",
            durationSeconds: 42,
            audioFileName: nil,
            waveformSamples: generateWaveform(seed: 11),
            promptUsed: "What small moment quietly made today worth remembering?",
            isFavorite: true,
            tapeNumber: 3,
            isDemoSeed: true,
            language: .en
        )

        let entry2 = JournalEntry(
            id: UUID(),
            createdAt: twoDaysAgo,
            title: "雨后晚风与慢下来的呼吸",
            transcript: "傍晚下了一场短促的阵雨，推开窗闻到泥土和栀子花的味道。把手机放到一边静坐了二十分钟，原本紧绷的待办清单忽然不再那么吵闹，心里变得很安静、很踏实。",
            mood: .calm,
            sentimentScore: 0.44,
            tags: ["雨后晚风", "内心平静", "慢呼吸"],
            reflection: "在喧嚣里为自己按下暂停键，本身就是一份难得的温柔定力。",
            durationSeconds: 36,
            audioFileName: nil,
            waveformSamples: generateWaveform(seed: 24),
            promptUsed: "今天哪个瞬间，让你忽然慢了下来？",
            isFavorite: true,
            tapeNumber: 2,
            isDemoSeed: true,
            language: .zh
        )

        let entry3 = JournalEntry(
            id: UUID(),
            createdAt: fiveDaysAgo,
            title: "Late-Night Idea Spark",
            transcript: "Right before midnight an idea for the new side project clicked together cleanly. Wrote down three rough wireframes on paper and felt that unmistakable spark of curiosity returning after a long week.",
            mood: .reflective,
            sentimentScore: 0.28,
            tags: ["Late Night", "Curiosity", "Side Project"],
            reflection: "Quiet midnight thoughts often reveal the honest direction your curiosity wants to explore.",
            durationSeconds: 51,
            audioFileName: nil,
            waveformSamples: generateWaveform(seed: 39),
            promptUsed: "What thought keeps gently tapping on your shoulder tonight?",
            isFavorite: false,
            tapeNumber: 1,
            isDemoSeed: true,
            language: .en
        )

        return [entry1, entry2, entry3]
    }
}

struct DailyPrompt: Identifiable, Hashable {
    let id: String
    let text: LocalizedText
    let category: LocalizedText

    static let curated: [DailyPrompt] = [
        DailyPrompt(
            id: "small-moment",
            text: LocalizedText(
                en: "What small moment quietly made today worth remembering?",
                zh: "今天有哪一个微小的瞬间，悄悄让这一天值得被记住？"
            ),
            category: LocalizedText(en: "EVENING ECHO", zh: "日落回响")
        ),
        DailyPrompt(
            id: "let-go",
            text: LocalizedText(
                en: "If you could set one heavy thought onto this tape and leave it here, what would it be?",
                zh: "如果可以把一个沉重的念头录进这盘磁带并暂时放下，它会是什么？"
            ),
            category: LocalizedText(en: "UNLOAD", zh: "轻装卸压")
        ),
        DailyPrompt(
            id: "energy-giver",
            text: LocalizedText(
                en: "What gave you energy today—and what quietly drained it?",
                zh: "今天什么事为你充了电，又是什么在悄悄消耗你？"
            ),
            category: LocalizedText(en: "ENERGY CHECK", zh: "能量觉察")
        ),
        DailyPrompt(
            id: "kind-note",
            text: LocalizedText(
                en: "Speak for 30 seconds to the version of yourself from one year ago.",
                zh: "用 30 秒，对一年前的自己说一段轻声的悄悄话。"
            ),
            category: LocalizedText(en: "TIME CAPSULE", zh: "时间胶囊")
        ),
        DailyPrompt(
            id: "creative-spark",
            text: LocalizedText(
                en: "What half-formed idea or curiosity keeps tapping on your shoulder this week?",
                zh: "这周有哪一个还没成形的灵感或好奇心，一直在轻敲你的肩膀？"
            ),
            category: LocalizedText(en: "CREATIVE FLOW", zh: "灵感微光")
        ),
        DailyPrompt(
            id: "soundtrack",
            text: LocalizedText(
                en: "If today had a color, a temperature, and a background sound, how would you describe it?",
                zh: "如果把今天描述成一种颜色、一种温度和一段环境音，它会是什么？"
            ),
            category: LocalizedText(en: "SENSORY", zh: "感官素描")
        ),
        DailyPrompt(
            id: "gratitude-tiny",
            text: LocalizedText(
                en: "Name one person, place, or quiet ritual you felt grateful for today.",
                zh: "说出一个今天让你心生感激的人、地方，或微小仪式。"
            ),
            category: LocalizedText(en: "GRATITUDE", zh: "温柔致谢")
        ),
        DailyPrompt(
            id: "tomorrow-wish",
            text: LocalizedText(
                en: "What does a gentle, unhurried tomorrow morning look like to you?",
                zh: "对你而言，一个松弛、不赶时间的明天早晨是什么模样？"
            ),
            category: LocalizedText(en: "MORNING LIGHT", zh: "明日微愿")
        )
    ]
}

struct MoodInsight: Identifiable {
    let id: String
    let icon: String
    let accentHex: UInt
    let title: LocalizedText
    let detail: LocalizedText
}

struct TapeExportPayload: Codable {
    let app: String
    let exportedAt: Date
    let privacyNote: String
    let entryCount: Int
    let entries: [JournalEntry]
}
