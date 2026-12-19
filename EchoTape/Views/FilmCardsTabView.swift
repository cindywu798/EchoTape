import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct RenderedFilmCardImage: Transferable {
    let pngData: Data
    let uiImage: UIImage

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            item.pngData
        }
    }
}

struct FilmCardsTabView: View {
    @EnvironmentObject var store: JournalStore

    @State private var selectedFrame: FilmFrameStyle = .kodakWarm
    @State private var customQuote: String = ""
    @State private var showDateStamp: Bool = true
    @State private var showTags: Bool = true
    @State private var renderedCard: RenderedFilmCardImage? = nil
    @State private var exportNotice: String? = nil

    private var activeEntry: JournalEntry? {
        if let id = store.selectedFilmEntryID,
           let match = store.entries.first(where: { $0.id == id }) {
            return match
        }
        return store.entries.first
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                if let entry = activeEntry {
                    entrySelectorStrip(activeEntry: entry)

                    framePickerStrip

                    // Live Film Card Preview
                    FilmCardArtworkView(
                        entry: entry,
                        frameStyle: selectedFrame,
                        quoteText: resolvedQuote(for: entry),
                        showDateStamp: showDateStamp,
                        showTags: showTags,
                        language: store.language
                    )
                    .shadow(color: Color.black.opacity(0.55), radius: 18, x: 0, y: 10)

                    customizationCard(for: entry)

                    exportBar(for: entry)
                } else {
                    emptyFilmStudioCard
                }

                Spacer(minLength: 28)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .onAppear {
            syncQuoteAndRender()
        }
        .onChange(of: store.selectedFilmEntryID) { _ in
            syncQuoteAndRender()
        }
        .onChange(of: selectedFrame) { _ in
            renderCurrentCard()
        }
        .onChange(of: customQuote) { _ in
            renderCurrentCard()
        }
        .onChange(of: showDateStamp) { _ in
            renderCurrentCard()
        }
        .onChange(of: showTags) { _ in
            renderCurrentCard()
        }
        .onChange(of: store.language) { _ in
            renderCurrentCard()
        }
    }

    private func resolvedQuote(for entry: JournalEntry) -> String {
        let trimmed = customQuote.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? entry.transcript : trimmed
    }

    // MARK: - Entry Selector Strip

    private func entrySelectorStrip(activeEntry: JournalEntry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("CHOOSE A TAPE", "选择磁带生成日签", lang: store.language))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundColor(EchoTheme.stoneMuted)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.entries) { entry in
                        let selected = entry.id == activeEntry.id
                        Button {
                            store.selectedFilmEntryID = entry.id
                            customQuote = entry.transcript
                            SoundHapticsManager.shared.selectionTick()
                            renderCurrentCard()
                        } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(entry.mood.accentColor)
                                    .frame(width: 8, height: 8)
                                Text(entry.title)
                                    .font(.system(size: 12, weight: .semibold))
                                    .lineLimit(1)
                            }
                            .foregroundColor(selected ? EchoTheme.parchmentInk : EchoTheme.creamInk.opacity(0.85))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule().fill(selected ? EchoTheme.parchment : EchoTheme.studioCard)
                            )
                            .overlay(
                                Capsule().stroke(selected ? entry.mood.accentColor : EchoTheme.walnutBorder, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Analog Film Frame Picker

    private var framePickerStrip: some View {
        HStack(spacing: 8) {
            ForEach(FilmFrameStyle.allCases) { style in
                let isSelected = selectedFrame == style
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedFrame = style
                    }
                    SoundHapticsManager.shared.deckClick(heavy: false)
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: style.iconName)
                            .font(.system(size: 14, weight: .bold))
                        Text(style.title.value(store.language))
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundColor(isSelected ? .white : EchoTheme.stoneMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(isSelected ? EchoTheme.amber : EchoTheme.studioCard)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(isSelected ? EchoTheme.amber : EchoTheme.walnutBorder, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Quote Customization Card

    private func customizationCard(for entry: JournalEntry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L("QUOTE EXCERPT", "日签文案编辑", lang: store.language))
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(EchoTheme.stoneMuted)
                Spacer()
                Button(L("Transcript", "原话", lang: store.language)) {
                    customQuote = entry.transcript
                    SoundHapticsManager.shared.selectionTick()
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(EchoTheme.amber)

                Text("•").foregroundColor(EchoTheme.stoneDim)

                Button(L("Reflection", "回响", lang: store.language)) {
                    customQuote = entry.reflection
                    SoundHapticsManager.shared.selectionTick()
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(EchoTheme.sage)
            }

            TextEditor(text: $customQuote)
                .scrollContentBackground(.hidden)
                .font(.system(size: 14))
                .foregroundColor(EchoTheme.creamInk)
                .frame(minHeight: 72, maxHeight: 110)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 12).fill(EchoTheme.espressoDeep))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(EchoTheme.walnutBorder, lineWidth: 1))

            HStack(spacing: 12) {
                Toggle(isOn: $showDateStamp) {
                    Text(L("Date Stamp", "日期印记", lang: store.language))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(EchoTheme.creamInk)
                }
                .tint(EchoTheme.amber)

                Toggle(isOn: $showTags) {
                    Text(L("Theme Tags", "主题标签", lang: store.language))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(EchoTheme.creamInk)
                }
                .tint(EchoTheme.sage)
            }
        }
        .padding(14)
        .analogSurface(cornerRadius: 18)
    }

    // MARK: - Export & ShareLink Bar (iOS 16 ImageRenderer + ShareLink)

    private func exportBar(for entry: JournalEntry) -> some View {
        VStack(spacing: 8) {
            if let rendered = renderedCard {
                ShareLink(
                    item: rendered,
                    preview: SharePreview(
                        entry.title,
                        image: Image(uiImage: rendered.uiImage)
                    )
                ) {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .bold))
                        Text(L("Share / Save 35mm Film Card", "导出 / 分享 35mm 胶片日签", lang: store.language))
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundColor(EchoTheme.parchmentInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(EchoTheme.parchment)
                    )
                }
            } else {
                Button {
                    renderCurrentCard()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle.angled")
                        Text(L("Prepare Film Card PNG", "生成高清日签图片", lang: store.language))
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 16).fill(EchoTheme.amber))
                }
                .buttonStyle(.plain)
            }

            if let note = exportNotice {
                Text(note)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(EchoTheme.sage)
            }
        }
    }

    private var emptyFilmStudioCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "camera.filters")
                .font(.system(size: 38))
                .foregroundColor(EchoTheme.amber)
            Text(L("Record a tape to develop your first film card", "先录一盘磁带，再来冲洗你的第一张胶片日签", lang: store.language))
                .font(.system(size: 15, weight: .bold, design: .serif))
                .foregroundColor(EchoTheme.creamInk)
                .multilineTextAlignment(.center)
        }
        .padding(34)
        .frame(maxWidth: .infinity)
        .analogSurface(cornerRadius: 20)
    }

    private func syncQuoteAndRender() {
        if let entry = activeEntry {
            if customQuote.isEmpty || store.entries.contains(where: { $0.transcript == customQuote || $0.reflection == customQuote }) {
                customQuote = entry.transcript
            }
            renderCurrentCard()
        }
    }

    @MainActor
    private func renderCurrentCard() {
        guard let entry = activeEntry else {
            renderedCard = nil
            return
        }
        let artwork = FilmCardArtworkView(
            entry: entry,
            frameStyle: selectedFrame,
            quoteText: resolvedQuote(for: entry),
            showDateStamp: showDateStamp,
            showTags: showTags,
            language: store.language
        )
        .frame(width: 360)

        let renderer = ImageRenderer(content: artwork)
        renderer.scale = 3.0
        if let uiImage = renderer.uiImage, let data = uiImage.pngData() {
            renderedCard = RenderedFilmCardImage(pngData: data, uiImage: uiImage)
        }
    }
}

// MARK: - High-Craft 35mm Film / Polaroid Mood Card Artwork

struct FilmCardArtworkView: View {
    let entry: JournalEntry
    let frameStyle: FilmFrameStyle
    let quoteText: String
    let showDateStamp: Bool
    let showTags: Bool
    let language: AppLanguage

    private var filmDateStamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy · MM · dd"
        return formatter.string(from: entry.createdAt)
    }

    var body: some View {
        switch frameStyle {
        case .kodakWarm:
            kodak35mmCard
        case .midnightCassette:
            midnightCassetteCard
        case .minimalCream:
            minimalCreamCard
        }
    }

    // 1. Kodak Warm 35mm
    private var kodak35mmCard: some View {
        VStack(spacing: 0) {
            // Top film strip rebate
            HStack {
                Text("◀ 36A")
                Spacer()
                Text(frameStyle.filmStockCode)
                Spacer()
                Text("ECHO 400 ▶")
            }
            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
            .foregroundColor(EchoTheme.gold)
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 8)

            HStack(spacing: 8) {
                sprocketColumn
                // Inner warm film photo frame
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        HStack(spacing: 5) {
                            Image(systemName: entry.mood.sfSymbol)
                                .font(.system(size: 11, weight: .bold))
                            Text(entry.mood.title.value(language).uppercased())
                                .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(entry.mood.accentColor))

                        Spacer()

                        Text(entry.formattedDuration)
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundColor(EchoTheme.parchmentSubtle)
                    }

                    Text(entry.title)
                        .font(.system(size: 19, weight: .bold, design: .serif))
                        .foregroundColor(EchoTheme.parchmentInk)

                    Text("“\(quoteText)”")
                        .font(.system(size: 14.5, weight: .regular, design: .serif))
                        .foregroundColor(EchoTheme.parchmentInk.opacity(0.88))
                        .lineSpacing(4)
                        .lineLimit(6)

                    // Waveform signature
                    MiniWaveformStrip(
                        samples: entry.waveformSamples,
                        progress: 0.65,
                        activeColor: entry.mood.accentColor
                    )
                    .frame(height: 24)
                    .padding(.vertical, 2)

                    if showTags {
                        HStack(spacing: 6) {
                            ForEach(entry.tags.prefix(3), id: \.self) { tag in
                                Text("#\(tag)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(EchoTheme.parchmentInk.opacity(0.8))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(entry.mood.accentColor.opacity(0.16)))
                            }
                        }
                    }

                    HStack {
                        Text("ECHOTAPE • 回声磁带")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundColor(EchoTheme.parchmentSubtle)
                        Spacer()
                        if showDateStamp {
                            Text(filmDateStamp)
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(EchoTheme.amber)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(18)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [EchoTheme.parchment, Color(hex: 0xF3E6D3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                sprocketColumn
            }
            .padding(.horizontal, 8)

            // Bottom film strip rebate
            HStack {
                Text(entry.tapeCatalogCode)
                Spacer()
                Text("100% ON-DEVICE")
            }
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .foregroundColor(EchoTheme.gold.opacity(0.82))
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(hex: 0x161311))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(EchoTheme.amber.opacity(0.55), lineWidth: 1.5)
        )
    }

    private var sprocketColumn: some View {
        VStack(spacing: 12) {
            ForEach(0..<9, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 2.5)
                    .fill(Color(hex: 0x2B2521))
                    .frame(width: 9, height: 14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 2.5)
                            .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                    )
            }
        }
    }

    // 2. Midnight Cassette
    private var midnightCassetteCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(frameStyle.filmStockCode)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(entry.mood.accentColor)
                    Text(entry.title)
                        .font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundColor(EchoTheme.creamInk)
                }
                Spacer()
                ZStack {
                    Circle()
                        .fill(entry.mood.accentColor.opacity(0.22))
                        .frame(width: 44, height: 44)
                    Image(systemName: entry.mood.sfSymbol)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(entry.mood.accentColor)
                }
            }

            // Static analog reel emblem window
            HStack(spacing: 14) {
                staticReelIcon(color: EchoTheme.sage)
                MiniWaveformStrip(
                    samples: entry.waveformSamples,
                    progress: 1.0,
                    activeColor: entry.mood.accentColor
                )
                .frame(height: 28)
                staticReelIcon(color: EchoTheme.coral)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(hex: 0x100E0D))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(entry.mood.accentColor.opacity(0.45), lineWidth: 1)
            )

            Text("“\(quoteText)”")
                .font(.system(size: 15, weight: .regular, design: .serif))
                .foregroundColor(EchoTheme.creamInk.opacity(0.92))
                .lineSpacing(5)
                .lineLimit(6)

            if showTags {
                HStack(spacing: 6) {
                    ForEach(entry.tags.prefix(3), id: \.self) { tag in
                        Text("#\(tag)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundColor(entry.mood.accentColor)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(entry.mood.softBackground))
                    }
                }
            }

            Divider().background(EchoTheme.walnutBorder)

            HStack {
                Text("\(entry.mood.title.value(language)) • \(entry.tapeCatalogCode)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(EchoTheme.stoneMuted)
                Spacer()
                if showDateStamp {
                    Text(filmDateStamp)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(EchoTheme.amber)
                }
            }
        }
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x241F1D), Color(hex: 0x151211)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(entry.mood.accentColor.opacity(0.55), lineWidth: 1.5)
        )
    }

    private func staticReelIcon(color: Color) -> some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.24))
                .frame(width: 30, height: 30)
            Circle()
                .stroke(color, lineWidth: 2.5)
                .frame(width: 22, height: 22)
            Circle()
                .fill(Color(hex: 0x100E0D))
                .frame(width: 10, height: 10)
        }
    }

    // 3. Minimal Cream (Archival Polaroid)
    private var minimalCreamCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Color aura header block
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Circle()
                        .fill(entry.mood.accentColor)
                        .frame(width: 11, height: 11)
                    Text(entry.mood.title.value(language).uppercased())
                        .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                        .tracking(1.2)
                        .foregroundColor(EchoTheme.parchmentInk)
                    Spacer()
                    Text(entry.tapeCatalogCode)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundColor(EchoTheme.parchmentSubtle)
                }

                Text(entry.title)
                    .font(.system(size: 21, weight: .bold, design: .serif))
                    .foregroundColor(EchoTheme.parchmentInk)

                Text(quoteText)
                    .font(.system(size: 14.5, weight: .regular, design: .serif))
                    .foregroundColor(EchoTheme.parchmentInk.opacity(0.85))
                    .lineSpacing(5)
                    .lineLimit(6)
            }
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(entry.mood.accentColor.opacity(0.09))
            )

            MiniWaveformStrip(
                samples: entry.waveformSamples,
                progress: 0.8,
                activeColor: entry.mood.accentColor
            )
            .frame(height: 24)

            if showTags {
                HStack(spacing: 6) {
                    ForEach(entry.tags.prefix(3), id: \.self) { tag in
                        Text("#\(tag)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundColor(EchoTheme.parchmentSubtle)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().stroke(EchoTheme.parchmentInk.opacity(0.18), lineWidth: 1))
                    }
                }
            }

            HStack {
                Text("EchoTape · 回声磁带")
                    .font(.system(size: 11, weight: .bold, design: .serif))
                    .foregroundColor(EchoTheme.parchmentInk)
                Spacer()
                if showDateStamp {
                    Text(filmDateStamp)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(EchoTheme.parchmentSubtle)
                }
            }
            .padding(.top, 4)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(EchoTheme.parchment)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color(hex: 0xDFD2BF), lineWidth: 1.5)
        )
    }
}
