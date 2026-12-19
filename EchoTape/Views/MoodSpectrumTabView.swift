import SwiftUI

struct MoodSpectrumTabView: View {
    @EnvironmentObject var store: JournalStore
    let onSelectEntryForFilm: (JournalEntry) -> Void

    @State private var displayedMonth: Date = Date()
    @State private var selectedDay: Date? = Date()

    private var calendar: Calendar { Calendar.current }

    private var monthTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = store.language == .en ? "MMMM yyyy" : "yyyy年 M月"
        return formatter.string(from: displayedMonth)
    }

    private var weekdaySymbols: [String] {
        store.language == .en
            ? ["S", "M", "T", "W", "T", "F", "S"]
            : ["日", "一", "二", "三", "四", "五", "六"]
    }

    private var monthDays: [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: displayedMonth),
              let range = calendar.range(of: .day, in: .month, for: displayedMonth) else {
            return []
        }
        let firstWeekday = calendar.component(.weekday, from: monthInterval.start)
        var slots: [Date?] = Array(repeating: nil, count: max(0, firstWeekday - 1))
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: monthInterval.start) {
                slots.append(date)
            }
        }
        return slots
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                summaryStatsRow
                monthlyCalendarCard
                if let selected = selectedDay {
                    selectedDayEntriesCard(for: selected)
                }
                moodDistributionCard
                recurringThemesCard
                patternInsightsCard
                Spacer(minLength: 28)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
    }

    // MARK: - Top Metrics Strip

    private var summaryStatsRow: some View {
        HStack(spacing: 10) {
            metricTile(
                value: "\(store.entries.count)",
                label: L("Tapes Saved", "磁带总数", lang: store.language),
                icon: "recordingtape",
                accent: EchoTheme.amber
            )
            metricTile(
                value: "\(max(1, store.totalRecordedMinutes))m",
                label: L("Voice Time", "录音时长", lang: store.language),
                icon: "waveform",
                accent: EchoTheme.sage
            )
            metricTile(
                value: "\(store.entries.filter { $0.isFavorite }.count)",
                label: L("Starred", "珍藏磁带", lang: store.language),
                icon: "heart.fill",
                accent: EchoTheme.coral
            )
        }
    }

    private func metricTile(value: String, label: String, icon: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(accent)
                Spacer()
            }
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .foregroundColor(EchoTheme.creamInk)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(EchoTheme.stoneMuted)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .analogSurface(cornerRadius: 16)
    }

    // MARK: - Monthly Mood Color Spectrum Calendar

    private var monthlyCalendarCard: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("MOOD SPECTRUM CALENDAR", "情绪光谱日历", lang: store.language))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundColor(EchoTheme.amber)
                    Text(monthTitle)
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundColor(EchoTheme.creamInk)
                }

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        shiftMonth(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(EchoTheme.creamInk)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(EchoTheme.studioCardElevated))
                    }
                    .buttonStyle(.plain)

                    Button {
                        shiftMonth(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(EchoTheme.creamInk)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(EchoTheme.studioCardElevated))
                    }
                    .buttonStyle(.plain)
                }
            }

            // Weekday header
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(0..<weekdaySymbols.count, id: \.self) { idx in
                    Text(weekdaySymbols[idx])
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(EchoTheme.stoneDim)
                        .frame(maxWidth: .infinity)
                }
            }

            // Calendar day cells
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(0..<monthDays.count, id: \.self) { index in
                    if let date = monthDays[index] {
                        calendarDayCell(for: date)
                    } else {
                        Color.clear.frame(height: 38)
                    }
                }
            }

            // Color Legend
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(TapeMood.allCases) { mood in
                        HStack(spacing: 4) {
                            Circle()
                                .fill(mood.accentColor)
                                .frame(width: 8, height: 8)
                            Text(mood.title.value(store.language))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundColor(EchoTheme.stoneMuted)
                        }
                    }
                }
            }
        }
        .padding(16)
        .analogSurface(cornerRadius: 20)
    }

    private func calendarDayCell(for date: Date) -> some View {
        let dayNum = calendar.component(.day, from: date)
        let dayEntries = store.entries(on: date)
        let mood = dayEntries.first?.mood
        let isToday = calendar.isDateInToday(date)
        let isSelected = selectedDay.map { calendar.isDate($0, inSameDayAs: date) } ?? false

        return Button {
            selectedDay = date
            SoundHapticsManager.shared.selectionTick()
        } label: {
            VStack(spacing: 2) {
                Text("\(dayNum)")
                    .font(.system(size: 12.5, weight: mood != nil || isToday ? .bold : .medium, design: .monospaced))
                    .foregroundColor(mood != nil ? .white : (isToday ? EchoTheme.amber : EchoTheme.creamInk.opacity(0.75)))

                if dayEntries.count > 1 {
                    HStack(spacing: 2) {
                        ForEach(dayEntries.prefix(3)) { item in
                            Circle()
                                .fill(Color.white.opacity(0.9))
                                .frame(width: 3.5, height: 3.5)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 38)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(mood != nil ? mood!.accentColor.opacity(0.88) : EchoTheme.espressoDeep.opacity(0.85))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(
                        isSelected ? EchoTheme.parchment : (isToday ? EchoTheme.amber : Color.clear),
                        lineWidth: isSelected ? 2 : 1.2
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func selectedDayEntriesCard(for date: Date) -> some View {
        let dayEntries = store.entries(on: date)
        let formatter = DateFormatter()
        formatter.dateStyle = .medium

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(formatter.string(from: date))
                    .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                    .foregroundColor(EchoTheme.amber)
                Spacer()
                Text(L("\(dayEntries.count) tape\(dayEntries.count == 1 ? "" : "s")", "\(dayEntries.count) 盘磁带", lang: store.language))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(EchoTheme.stoneMuted)
            }

            if dayEntries.isEmpty {
                Text(L("No voice tapes recorded on this day.", "这一天还没有录制声音磁带。", lang: store.language))
                    .font(.system(size: 13))
                    .foregroundColor(EchoTheme.stoneDim)
            } else {
                ForEach(dayEntries) { entry in
                    HStack(spacing: 10) {
                        Circle()
                            .fill(entry.mood.accentColor)
                            .frame(width: 10, height: 10)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.title)
                                .font(.system(size: 14, weight: .bold, design: .serif))
                                .foregroundColor(EchoTheme.creamInk)
                            Text(entry.transcript)
                                .font(.system(size: 12))
                                .foregroundColor(EchoTheme.stoneMuted)
                                .lineLimit(2)
                        }
                        Spacer()
                        Button {
                            onSelectEntryForFilm(entry)
                        } label: {
                            Image(systemName: "camera.filters")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(EchoTheme.amber)
                                .padding(8)
                                .background(Circle().fill(EchoTheme.amber.opacity(0.16)))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(EchoTheme.espressoDeep))
                }
            }
        }
        .padding(14)
        .analogSurface(cornerRadius: 18)
    }

    // MARK: - Mood Distribution Chart

    private var moodDistributionCard: some View {
        let total = max(1, store.entries.count)
        let counts = store.moodCounts

        return VStack(alignment: .leading, spacing: 12) {
            Text(L("MOOD DISTRIBUTION", "情绪色彩分布", lang: store.language))
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundColor(EchoTheme.stoneMuted)

            // Stacked analog spectrum bar
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(counts.filter { $0.count > 0 }, id: \.mood.id) { item in
                        let ratio = CGFloat(item.count) / CGFloat(total)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(item.mood.accentColor)
                            .frame(width: max(8, (geo.size.width - 10) * ratio))
                    }
                }
            }
            .frame(height: 14)

            // Breakdown rows
            VStack(spacing: 8) {
                ForEach(counts, id: \.mood.id) { item in
                    let pct = store.entries.isEmpty ? 0 : Int((Double(item.count) / Double(total) * 100.0).rounded())
                    HStack(spacing: 10) {
                        Image(systemName: item.mood.sfSymbol)
                            .font(.system(size: 12))
                            .foregroundColor(item.mood.accentColor)
                            .frame(width: 18)
                        Text(item.mood.title.value(store.language))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(EchoTheme.creamInk)
                            .frame(width: 78, alignment: .leading)

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(EchoTheme.espressoDeep)
                                    .frame(height: 8)
                                Capsule()
                                    .fill(item.mood.accentColor)
                                    .frame(
                                        width: item.count == 0 ? 0 : max(8, geo.size.width * CGFloat(item.count) / CGFloat(total)),
                                        height: 8
                                    )
                            }
                        }
                        .frame(height: 8)

                        Text("\(pct)%")
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .foregroundColor(EchoTheme.stoneMuted)
                            .frame(width: 36, alignment: .trailing)
                    }
                }
            }
        }
        .padding(16)
        .analogSurface(cornerRadius: 20)
    }

    // MARK: - Top Recurring Themes Cloud

    private var recurringThemesCard: some View {
        let themes = store.topThemes(limit: 12)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L("RECURRING THEMES", "高频关键词云", lang: store.language))
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundColor(EchoTheme.stoneMuted)
                Spacer()
                Text(L("NaturalLanguage Local", "本地 NLP 提取", lang: store.language))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(EchoTheme.sage)
            }

            if themes.isEmpty {
                Text(L("Themes will appear automatically as you save voice tapes.", "保存磁带后，关键词将自动在此汇聚成云。", lang: store.language))
                    .font(.system(size: 13))
                    .foregroundColor(EchoTheme.stoneDim)
            } else {
                FlowTagLayout(horizontalSpacing: 8, verticalSpacing: 8) {
                    ForEach(0..<themes.count, id: \.self) { index in
                        let item = themes[index]
                        let isTop = index < 3
                        HStack(spacing: 5) {
                            Text("#\(item.tag)")
                                .font(.system(size: isTop ? 13 : 12, weight: .semibold))
                            Text("\(item.count)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.black.opacity(0.22)))
                        }
                        .foregroundColor(isTop ? EchoTheme.parchmentInk : EchoTheme.creamInk)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(isTop ? EchoTheme.parchment : EchoTheme.studioCardElevated)
                        )
                        .overlay(
                            Capsule()
                                .stroke(isTop ? EchoTheme.amber : EchoTheme.walnutBorder, lineWidth: 1)
                        )
                    }
                }
            }
        }
        .padding(16)
        .analogSurface(cornerRadius: 20)
    }

    // MARK: - On-Device Pattern Insights

    private var patternInsightsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("ON-DEVICE PATTERN INSIGHTS", "本地情绪规律洞察", lang: store.language))
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundColor(EchoTheme.stoneMuted)

            ForEach(store.insights) { insight in
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color(hex: insight.accentHex, alpha: 0.2))
                            .frame(width: 40, height: 40)
                        Image(systemName: insight.icon)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Color(hex: insight.accentHex))
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(insight.title.value(store.language))
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundColor(EchoTheme.creamInk)
                        Text(insight.detail.value(store.language))
                            .font(.system(size: 12.5))
                            .foregroundColor(EchoTheme.stoneMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(EchoTheme.espressoDeep))
            }
        }
        .padding(16)
        .analogSurface(cornerRadius: 20)
    }

    private func shiftMonth(by delta: Int) {
        if let next = calendar.date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = next
            SoundHapticsManager.shared.selectionTick()
        }
    }
}
