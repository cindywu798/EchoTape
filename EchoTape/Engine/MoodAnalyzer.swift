import Foundation
import NaturalLanguage

struct MoodAnalysisResult {
    let mood: TapeMood
    let sentimentScore: Double
    let tags: [String]
    let suggestedTitle: String
    let reflection: String
}

enum MoodAnalyzer {
    private static let moodKeywords: [TapeMood: [String]] = [
        .radiant: [
            "happy", "grateful", "thankful", "sunshine", "warm", "bright", "smile", "joy", "lucky", "wonderful", "glad", "coffee", "sunset", "golden", "celebrate", "proud", "blessed",
            "开心", "快乐", "感恩", "温暖", "阳光", "晴朗", "满足", "幸运", "明媚", "喜悦", "美好", "微笑", "治愈", "顺心", "落日", "咖啡"
        ],
        .calm: [
            "calm", "peace", "peaceful", "quiet", "slow", "breathe", "breath", "still", "relax", "rest", "serene", "gentle", "steady", "tea", "walk", "breeze", "cozy", "grounded",
            "平静", "安静", "松弛", "放松", "慢下来", "呼吸", "踏实", "惬意", "宁静", "微风", "散步", "泡茶", "独处", "安稳", "留白", "静坐"
        ],
        .reflective: [
            "think", "thought", "wonder", "reflect", "realize", "noticed", "memory", "midnight", "journal", "question", "clarity", "perspective", "curious", "pattern", "honest", "meaning",
            "思考", "沉思", "忽然", "意识到", "回顾", "深夜", "明白", "复盘", "好奇", "念头", "觉察", "意义", "记录", "内心", "领悟", "方向"
        ],
        .energized: [
            "excited", "energy", "spark", "build", "create", "flow", "momentum", "focus", "finished", "launch", "run", "gym", "workout", "inspired", "motivated", "fire", "bold", "ship",
            "兴奋", "灵感", "专注", "燃", "动力", "创造", "完成", "运动", "冲刺", "突破", "热忱", "能量", "出发", "推进", "高效", "行动"
        ],
        .tender: [
            "love", "miss", "kind", "soft", "friend", "family", "mom", "dad", "hug", "care", "heart", "sweet", "nostalgic", "vulnerable", "touching", "gentle", "companion",
            "温柔", "想念", "感动", "柔软", "家人", "朋友", "拥抱", "陪伴", "爱", "怀念", "心疼", "体贴", "细腻", "暖心", "牵挂", "珍惜"
        ],
        .stormy: [
            "tired", "anxious", "stress", "stressed", "heavy", "sad", "overwhelmed", "frustrated", "worried", "exhausted", "lonely", "hard", "difficult", "rain", "cry", "stuck", "burnout", "nervous",
            "累", "焦虑", "压力", "难过", "疲惫", "烦躁", "沉重", "迷茫", "委屈", "孤独", "低落", "崩溃", "担心", "紧张", "内耗", "失眠", "阴雨"
        ]
    ]

    private static let themeDictionary: [(keywords: [String], en: String, zh: String)] = [
        (["coffee", "tea", "matcha", "latte", "咖啡", "茶", "奶茶"], "Coffee Ritual", "慢饮时光"),
        (["walk", "sunset", "sunrise", "sky", "rain", "wind", "park", "散步", "落日", "日出", "晚风", "下雨", "天空"], "Outdoor Air", "自然微风"),
        (["work", "project", "meeting", "design", "code", "sketch", "ship", "工作", "项目", "会议", "设计", "代码", "灵感"], "Creative Flow", "心流创作"),
        (["friend", "family", "mom", "dad", "call", "dinner", "hug", "朋友", "家人", "妈妈", "晚餐", "聊天", "陪伴"], "Connection", "温暖联结"),
        (["sleep", "rest", "nap", "tired", "night", "midnight", "睡觉", "休息", "深夜", "失眠", "疲惫"], "Rest & Recharge", "休整蓄能"),
        (["music", "song", "book", "read", "movie", "film", "音乐", "读书", "电影", "胶片"], "Art & Sound", "声画栖息"),
        (["run", "gym", "yoga", "workout", "stretch", "运动", "跑步", "瑜伽", "健身"], "Body & Motion", "身体律动"),
        (["grateful", "thankful", "blessed", "lucky", "感恩", "幸运", "感谢", "珍惜"], "Gratitude", "微小感恩"),
        (["breath", "quiet", "peace", "still", "slow", "呼吸", "安静", "平静", "留白", "静坐"], "Stillness", "静心留白"),
        (["anxious", "stress", "heavy", "worried", "overwhelmed", "焦虑", "压力", "内耗", "迷茫"], "Letting Go", "情绪卸压")
    ]

    private static let englishStopWords: Set<String> = [
        "the", "and", "for", "that", "this", "with", "from", "have", "were", "been", "just",
        "very", "really", "today", "about", "into", "after", "before", "when", "what", "which",
        "their", "there", "would", "could", "should", "feel", "felt", "feeling", "make", "made",
        "some", "more", "most", "much", "also", "then", "than", "them", "they", "your", "mine",
        "only", "over", "still", "even", "back", "down", "here", "like", "little", "thing", "things"
    ]

    static func analyze(text: String, language: AppLanguage) -> MoodAnalysisResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return MoodAnalysisResult(
                mood: .calm,
                sentimentScore: 0.25,
                tags: language == .en ? ["Quiet Tape", "Fresh Start", "Mindful"] : ["空白磁带", "新的一页", "静心记录"],
                suggestedTitle: language == .en ? "Untitled Echo Tape" : "未命名回声磁带",
                reflection: compassionateReflection(for: .calm, topTag: nil, language: language)
            )
        }

        // 1. On-Device Apple NaturalLanguage Sentiment Score
        let nlSentiment = computeNLSentiment(for: trimmed)

        // 2. Bilingual Mood Lexicon Scoring
        let lower = trimmed.lowercased()
        var scores: [TapeMood: Double] = [:]
        for mood in TapeMood.allCases {
            scores[mood] = 0
        }

        for (mood, words) in moodKeywords {
            for word in words {
                if lower.contains(word) {
                    scores[mood, default: 0] += 1.4
                }
            }
        }

        // Blend Apple NLTagger sentiment into mood priors
        if let s = nlSentiment {
            if s >= 0.45 {
                scores[.radiant, default: 0] += 1.8
                scores[.energized, default: 0] += 0.9
            } else if s >= 0.12 {
                scores[.calm, default: 0] += 1.2
                scores[.tender, default: 0] += 0.9
            } else if s <= -0.35 {
                scores[.stormy, default: 0] += 2.2
            } else if s < 0.0 {
                scores[.reflective, default: 0] += 1.1
                scores[.stormy, default: 0] += 0.6
            } else {
                scores[.reflective, default: 0] += 1.0
            }
        }

        let detectedMood = scores.max { lhs, rhs in
            if lhs.value == rhs.value {
                return lhs.key.rawValue > rhs.key.rawValue
            }
            return lhs.value < rhs.value
        }?.key ?? .reflective

        let finalSentiment: Double
        if let s = nlSentiment {
            finalSentiment = max(-1.0, min(1.0, (s * 0.65) + (detectedMood.defaultSentiment * 0.35)))
        } else {
            finalSentiment = detectedMood.defaultSentiment
        }

        // 3. Extract 3 Key Themes / Tags using NaturalLanguage NLTagger (.lexicalClass) + Theme Dictionary
        let tags = extractTags(from: trimmed, mood: detectedMood, language: language)

        // 4. Suggested short title
        let suggestedTitle = makeTitle(from: trimmed, mood: detectedMood, tags: tags, language: language)

        // 5. Compassionate 1-sentence local reflection
        let reflection = compassionateReflection(for: detectedMood, topTag: tags.first, language: language)

        return MoodAnalysisResult(
            mood: detectedMood,
            sentimentScore: finalSentiment,
            tags: tags,
            suggestedTitle: suggestedTitle,
            reflection: reflection
        )
    }

    private static func computeNLSentiment(for text: String) -> Double? {
        guard !text.isEmpty else { return nil }
        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = text
        let (tag, _) = tagger.tag(at: text.startIndex, unit: .paragraph, scheme: .sentimentScore)
        if let raw = tag?.rawValue, let value = Double(raw) {
            return value
        }
        return nil
    }

    private static func extractTags(from text: String, mood: TapeMood, language: AppLanguage) -> [String] {
        let lower = text.lowercased()
        var found: [String] = []

        // First: high-signal bilingual theme mapping
        for item in themeDictionary {
            if item.keywords.contains(where: { lower.contains($0) }) {
                let label = language == .en ? item.en : item.zh
                if !found.contains(label) {
                    found.append(label)
                }
            }
            if found.count >= 3 { break }
        }

        // Second: Apple NaturalLanguage lexicalClass extraction (nouns & adjectives)
        if found.count < 3 {
            let tagger = NLTagger(tagSchemes: [.lexicalClass])
            tagger.string = text
            var frequency: [String: Int] = [:]
            let options: NLTagger.Options = [.omitPunctuation, .omitWhitespace, .omitOther, .joinNames]
            tagger.enumerateTags(
                in: text.startIndex..<text.endIndex,
                unit: .word,
                scheme: .lexicalClass,
                options: options
            ) { tag, tokenRange in
                guard let tag = tag else { return true }
                if tag == .noun || tag == .adjective || tag == .personalName || tag == .placeName {
                    let rawWord = String(text[tokenRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                    let cleaned = rawWord.lowercased()
                    let isCJK = rawWord.unicodeScalars.contains { $0.value >= 0x4E00 && $0.value <= 0x9FFF }
                    let validLength = isCJK ? rawWord.count >= 2 : cleaned.count >= 4
                    if validLength && !englishStopWords.contains(cleaned) {
                        let display = isCJK ? rawWord : rawWord.capitalized
                        frequency[display, default: 0] += 1
                    }
                }
                return true
            }

            let sortedTokens = frequency.sorted {
                if $0.value == $1.value { return $0.key.count > $1.key.count }
                return $0.value > $1.value
            }
            for (word, _) in sortedTokens {
                if !found.contains(word) {
                    found.append(word)
                }
                if found.count >= 3 { break }
            }
        }

        // Third: graceful mood-aligned fallback tags so every cassette has 3 crisp tags
        let fallbacks: [String]
        switch mood {
        case .radiant:
            fallbacks = language == .en ? ["Warm Light", "Daily Joy", "Gratitude"] : ["晴朗微光", "日常小确幸", "心怀感恩"]
        case .calm:
            fallbacks = language == .en ? ["Quiet Mind", "Unhurried", "Breathe"] : ["内心松弛", "慢节奏", "深呼吸"]
        case .reflective:
            fallbacks = language == .en ? ["Inner Clarity", "Perspective", "Note to Self"] : ["安静内观", "灵感复盘", "写给自己"]
        case .energized:
            fallbacks = language == .en ? ["Momentum", "Spark", "Forward"] : ["行动力", "灵感火花", "向前一步"]
        case .tender:
            fallbacks = language == .en ? ["Soft Heart", "Warmth", "Care"] : ["温柔片刻", "细腻心绪", "被治愈"]
        case .stormy:
            fallbacks = language == .en ? ["Unloading", "Self-Kindness", "Passing Clouds"] : ["情绪释放", "善待自己", "乌云会散"]
        }

        for fb in fallbacks where found.count < 3 {
            if !found.contains(fb) {
                found.append(fb)
            }
        }

        return Array(found.prefix(3))
    }

    private static func makeTitle(from text: String, mood: TapeMood, tags: [String], language: AppLanguage) -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        let timeLabelEN: String
        let timeLabelZH: String
        switch hour {
        case 5..<12:
            timeLabelEN = "Morning"
            timeLabelZH = "清晨"
        case 12..<17:
            timeLabelEN = "Afternoon"
            timeLabelZH = "午后"
        case 17..<21:
            timeLabelEN = "Golden Hour"
            timeLabelZH = "傍晚"
        default:
            timeLabelEN = "Midnight"
            timeLabelZH = "深夜"
        }

        if let firstTag = tags.first {
            return language == .en ? "\(timeLabelEN) • \(firstTag)" : "\(timeLabelZH) · \(firstTag)"
        }
        return language == .en
            ? "\(timeLabelEN) \(mood.title.en) Tape"
            : "\(timeLabelZH)\(mood.title.zh)磁带"
    }

    static func compassionateReflection(for mood: TapeMood, topTag: String?, language: AppLanguage) -> String {
        switch mood {
        case .radiant:
            if let tag = topTag {
                return language == .en
                    ? "Hold onto the warm light around \(tag)—these quiet bright moments anchor your whole week."
                    : "把这份围绕「\(tag)」的明亮暖意好好珍藏，它会成为这一周最稳妥的底气。"
            }
            return language == .en
                ? "You noticed the warmth in today—let that unhurried glow stay with you into tomorrow."
                : "你捕捉到了今天的明媚与光亮，愿这份轻盈继续陪伴明天的步伐。"
        case .calm:
            return language == .en
                ? "Giving yourself space to breathe and slow down is a quiet strength worth honoring."
                : "在忙碌的世界里主动按下暂停键，本身就是一份难得而温柔的定力。"
        case .reflective:
            return language == .en
                ? "Honest pauses like this turn noisy days into clear compass points for what matters next."
                : "这样坦诚的片刻沉思，会把纷杂的思绪沉淀成清晰的内心指南针。"
        case .energized:
            return language == .en
                ? "That spark of momentum is alive in your voice—ride the wave while leaving room to rest."
                : "你的声音里藏着清晰的热忱与行动力，尽情奔赴的同时也记得留一点喘息空间。"
        case .tender:
            return language == .en
                ? "Your willingness to feel deeply and speak gently is what keeps ordinary days luminous."
                : "愿意细腻地感受、温柔地表达，让平凡的日常拥有了被铭记的温度。"
        case .stormy:
            return language == .en
                ? "Thank you for voicing the heavy clouds out loud—setting them onto tape means you don't carry them alone."
                : "谢谢你把沉重的情绪坦诚地交给这盘磁带——说出来的那一刻，乌云已经轻了一半。"
        }
    }

    static func buildInsights(from entries: [JournalEntry]) -> [MoodInsight] {
        guard !entries.isEmpty else {
            return [
                MoodInsight(
                    id: "empty-start",
                    icon: "waveform",
                    accentHex: 0xE07A2F,
                    title: LocalizedText(en: "Your analog archive awaits", zh: "你的声音档案正待开启"),
                    detail: LocalizedText(
                        en: "Record a 30-second voice tape to unlock on-device mood patterns and recurring themes.",
                        zh: "录下第一段 30 秒语音随笔，即可在本地生成专属情绪规律与高频关键词。"
                    )
                )
            ]
        }

        var results: [MoodInsight] = []

        // Insight 1: Time of day calmest / brightest
        let calendar = Calendar.current
        var bucketScores: [String: (sum: Double, count: Int)] = [:]
        for entry in entries {
            let hour = calendar.component(.hour, from: entry.createdAt)
            let bucket: String
            switch hour {
            case 5..<12: bucket = "morning"
            case 12..<17: bucket = "afternoon"
            case 17..<21: bucket = "evening"
            default: bucket = "night"
            }
            let prev = bucketScores[bucket] ?? (0, 0)
            bucketScores[bucket] = (prev.sum + entry.sentimentScore, prev.count + 1)
        }
        if let best = bucketScores.max(by: { ($0.value.sum / Double($0.value.count)) < ($1.value.sum / Double($1.value.count)) }) {
            let enPeriod: String
            let zhPeriod: String
            switch best.key {
            case "morning": enPeriod = "the morning"; zhPeriod = "清晨"
            case "afternoon": enPeriod = "the afternoon"; zhPeriod = "午后"
            case "evening": enPeriod = "the evening"; zhPeriod = "傍晚"
            default: enPeriod = "late night"; zhPeriod = "深夜"
            }
            results.append(
                MoodInsight(
                    id: "time-rhythm",
                    icon: "moon.stars.fill",
                    accentHex: 0x4D9078,
                    title: LocalizedText(
                        en: "Brightest rhythm: \(enPeriod.capitalized)",
                        zh: "情绪最舒展时段：\(zhPeriod)"
                    ),
                    detail: LocalizedText(
                        en: "Your calmest and warmest reflections tend to happen in \(enPeriod) across \(best.value.count) saved tapes.",
                        zh: "在已保存的 \(best.value.count) 盘磁带中，你在\(zhPeriod)录下的声音往往最平和、最舒展。"
                    )
                )
            )
        }

        // Insight 2: Top recurring theme
        var tagCounts: [String: Int] = [:]
        for entry in entries {
            for tag in entry.tags {
                tagCounts[tag, default: 0] += 1
            }
        }
        if let topTag = tagCounts.max(by: { $0.value < $1.value }) {
            results.append(
                MoodInsight(
                    id: "top-theme",
                    icon: "sparkles",
                    accentHex: 0xE07A2F,
                    title: LocalizedText(
                        en: "Top recurring theme: \(topTag.key)",
                        zh: "近期高频关键词：\(topTag.key)"
                    ),
                    detail: LocalizedText(
                        en: "Detected locally on-device in \(topTag.value) tape\(topTag.value == 1 ? "" : "s") using Apple NaturalLanguage.",
                        zh: "由本地 Apple NaturalLanguage 引擎在 \(topTag.value) 盘磁带中自动提取，全程零联网。"
                    )
                )
            )
        }

        // Insight 3: Dominant mood palette
        var moodCounts: [TapeMood: Int] = [:]
        for entry in entries {
            moodCounts[entry.mood, default: 0] += 1
        }
        if let topMood = moodCounts.max(by: { $0.value < $1.value }) {
            let pct = Int((Double(topMood.value) / Double(entries.count) * 100.0).rounded())
            results.append(
                MoodInsight(
                    id: "dominant-mood",
                    icon: topMood.key.sfSymbol,
                    accentHex: topMood.key.hexValue,
                    title: LocalizedText(
                        en: "Dominant tape tone: \(topMood.key.title.en) (\(pct)%)",
                        zh: "主色调情绪：\(topMood.key.title.zh)（\(pct)%）"
                    ),
                    detail: LocalizedText(
                        en: topMood.key.subtitle.en + " — keep capturing quick 30–60s voice dumps to watch your monthly spectrum evolve.",
                        zh: topMood.key.subtitle.zh + "——坚持每天 30–60 秒语音倾诉，看见完整的情绪光谱演变。"
                    )
                )
            )
        }

        return results
    }
}
