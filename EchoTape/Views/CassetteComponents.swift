import SwiftUI

// MARK: - Spinning Cassette Reel

struct TapeReelView: View {
    let accentColor: Color
    let isSpinning: Bool
    let tapeFullness: Double // 0.25 ... 0.95
    var diameter: CGFloat = 56
    var speedMultiplier: Double = 1.0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isSpinning)) { timeline in
            let seconds = timeline.date.timeIntervalSinceReferenceDate
            let angleDegrees: Double = isSpinning ? (seconds * 92.0 * speedMultiplier).truncatingRemainder(dividingBy: 360.0) : 0.0
            reelBody(rotationDegrees: angleDegrees)
        }
        .frame(width: diameter, height: diameter)
    }

    private func reelBody(rotationDegrees: Double) -> some View {
        let clampedFull = max(0.25, min(0.95, tapeFullness))
        let outerRibbonSize: CGFloat = diameter * (0.64 + CGFloat(clampedFull) * 0.34)
        let hubSize: CGFloat = diameter * 0.56
        let holeSize: CGFloat = diameter * 0.28

        return ZStack {
            // Outer magnetic ribbon pack
            Circle()
                .fill(Color(hex: 0x251E1B))
                .frame(width: outerRibbonSize, height: outerRibbonSize)
                .overlay(
                    Circle()
                        .stroke(Color(hex: 0x3D322B), lineWidth: 1.5)
                )

            // Subtle ribbon groove ring
            Circle()
                .stroke(accentColor.opacity(0.28), lineWidth: 1)
                .frame(width: outerRibbonSize * 0.86, height: outerRibbonSize * 0.86)

            // Glowing colored spool ring
            Circle()
                .fill(
                    RadialGradient(
                        colors: [accentColor.opacity(0.95), accentColor.opacity(0.65)],
                        center: .center,
                        startRadius: holeSize * 0.4,
                        endRadius: hubSize * 0.55
                    )
                )
                .frame(width: hubSize, height: hubSize)
                .shadow(color: accentColor.opacity(isSpinning ? 0.55 : 0.2), radius: isSpinning ? 8 : 3)

            // Spoke teeth (rotating)
            ZStack {
                ForEach(0..<6, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(EchoTheme.espressoDeep)
                        .frame(width: diameter * 0.065, height: diameter * 0.14)
                        .offset(y: -diameter * 0.16)
                        .rotationEffect(.degrees(Double(index) * 60.0))
                }
            }
            .rotationEffect(.degrees(rotationDegrees))

            // Center spindle hole
            Circle()
                .fill(EchoTheme.espressoDeep)
                .frame(width: holeSize, height: holeSize)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                )
        }
    }
}

// MARK: - 60fps Fluid Audio Waveform Canvas

struct FluidWaveformCanvas: View {
    let levels: [Double]
    let accentColor: Color
    let secondaryColor: Color
    let isActive: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isActive)) { timeline in
            let phase: Double = timeline.date.timeIntervalSinceReferenceDate * 4.2
            Canvas { context, size in
                let width: CGFloat = size.width
                let height: CGFloat = size.height
                let midY: CGFloat = height / 2.0
                let count: Int = max(2, levels.count)

                // 1. Subtle center reference line
                var baseline = Path()
                baseline.move(to: CGPoint(x: 0, y: midY))
                baseline.addLine(to: CGPoint(x: width, y: midY))
                context.stroke(baseline, with: .color(Color.white.opacity(0.10)), lineWidth: 1.0)

                // 2. Tactile vertical meter bars
                let barSpacing: CGFloat = width / CGFloat(count)
                let barWidth: CGFloat = max(2.0, barSpacing * 0.46)
                for index in 0..<count {
                    let rawLevel: Double = index < levels.count ? levels[index] : 0.14
                    let idleBreath: Double = isActive ? 0.0 : (0.04 * sin(Double(index) * 0.45))
                    let effective: Double = max(0.08, min(1.0, rawLevel + idleBreath))
                    let barHeight: CGFloat = max(4.0, CGFloat(effective) * (height * 0.78))
                    let x: CGFloat = (CGFloat(index) + 0.5) * barSpacing - (barWidth / 2.0)
                    let rect = CGRect(x: x, y: midY - barHeight / 2.0, width: barWidth, height: barHeight)
                    let barPath = Path(roundedRect: rect, cornerRadius: barWidth / 2.0)
                    let alpha: Double = isActive ? (0.30 + effective * 0.50) : 0.24
                    context.fill(barPath, with: .color(accentColor.opacity(alpha)))
                }

                // 3. Smooth luminous fluid wave ribbon
                var wavePath = Path()
                var mirrorPath = Path()
                for index in 0..<count {
                    let progress: Double = Double(index) / Double(count - 1)
                    let x: CGFloat = CGFloat(progress) * width
                    let sample: Double = index < levels.count ? levels[index] : 0.14
                    let envelope: Double = sin(progress * Double.pi)
                    let harmonic: Double = sin(progress * 10.0 + (isActive ? phase : 0.8))
                    let amp: Double = (isActive ? sample : 0.22) * envelope * harmonic * Double(height) * 0.42
                    let y: CGFloat = midY + CGFloat(amp)
                    let yMirror: CGFloat = midY - CGFloat(amp * 0.55)

                    if index == 0 {
                        wavePath.move(to: CGPoint(x: x, y: y))
                        mirrorPath.move(to: CGPoint(x: x, y: yMirror))
                    } else {
                        wavePath.addLine(to: CGPoint(x: x, y: y))
                        mirrorPath.addLine(to: CGPoint(x: x, y: yMirror))
                    }
                }

                let gradient = Gradient(colors: [secondaryColor, accentColor, EchoTheme.gold])
                let shading = GraphicsContext.Shading.linearGradient(
                    gradient,
                    startPoint: CGPoint(x: 0, y: midY),
                    endPoint: CGPoint(x: width, y: midY)
                )

                context.stroke(
                    mirrorPath,
                    with: .color(secondaryColor.opacity(isActive ? 0.42 : 0.18)),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
                )
                context.stroke(
                    wavePath,
                    with: shading,
                    style: StrokeStyle(lineWidth: isActive ? 2.6 : 1.8, lineCap: .round, lineJoin: .round)
                )
            }
        }
    }
}

// MARK: - Analog Cassette Deck (Record Deck Centerpiece)

struct AnalogCassetteDeckView: View {
    let mood: TapeMood
    let isRecording: Bool
    let elapsedSeconds: Double
    let levels: [Double]
    let language: AppLanguage
    let isOnDeviceSpeech: Bool

    private var formattedTimer: String {
        let total = max(0, Int(elapsedSeconds))
        let m = total / 60
        let s = total % 60
        return String(format: "%02d:%02d", m, s)
    }

    var body: some View {
        let progress = min(1.0, elapsedSeconds / 60.0)
        let leftFullness = max(0.30, 0.88 - progress * 0.45)
        let rightFullness = min(0.92, 0.36 + progress * 0.48)

        VStack(spacing: 0) {
            // Outer brushed walnut cassette shell
            VStack(spacing: 12) {
                // Top corner screws & label stripe
                HStack {
                    screwDot
                    Spacer()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(isRecording ? EchoTheme.coral : mood.accentColor)
                            .frame(width: 7, height: 7)
                            .shadow(color: isRecording ? EchoTheme.coral : .clear, radius: 5)
                        Text(isRecording
                             ? L("REC • ON-DEVICE", "录音中 · 本地离线", lang: language)
                             : L("READY • SIDE A", "待机 · A面磁带", lang: language))
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .tracking(1.1)
                            .foregroundColor(isRecording ? EchoTheme.coral : EchoTheme.stoneMuted)
                    }
                    Spacer()
                    screwDot
                }

                // Parchment Cassette Paper Label
                VStack(spacing: 10) {
                    // Colored mood header band
                    HStack {
                        HStack(spacing: 5) {
                            Image(systemName: mood.sfSymbol)
                                .font(.system(size: 11, weight: .bold))
                            Text(mood.title.value(language).uppercased())
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .tracking(0.8)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(mood.accentColor))

                        Spacer()

                        Text(language == .en ? "EN-US • C60" : "ZH-CN • C60")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(EchoTheme.parchmentSubtle)
                    }

                    // Recessed dark acrylic tape window with dual reels + fluid waveform
                    HStack(spacing: 10) {
                        TapeReelView(
                            accentColor: EchoTheme.sage,
                            isSpinning: isRecording,
                            tapeFullness: leftFullness,
                            diameter: 54,
                            speedMultiplier: 1.05
                        )

                        FluidWaveformCanvas(
                            levels: levels,
                            accentColor: isRecording ? EchoTheme.amber : mood.accentColor,
                            secondaryColor: EchoTheme.sage,
                            isActive: isRecording
                        )
                        .frame(height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        TapeReelView(
                            accentColor: EchoTheme.coral,
                            isSpinning: isRecording,
                            tapeFullness: rightFullness,
                            diameter: 54,
                            speedMultiplier: 0.92
                        )
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(EchoTheme.espressoDeep)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(Color(hex: 0x3F352E), lineWidth: 1.5)
                            )
                    )

                    // Timer + target progress bar
                    HStack(spacing: 10) {
                        Text(formattedTimer)
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundColor(EchoTheme.parchmentInk)

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(EchoTheme.parchmentInk.opacity(0.12))
                                    .frame(height: 5)
                                Capsule()
                                    .fill(isRecording ? EchoTheme.amber : mood.accentColor)
                                    .frame(width: max(6, geo.size.width * CGFloat(progress)), height: 5)
                            }
                        }
                        .frame(height: 5)

                        Text("01:00")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(EchoTheme.parchmentSubtle)
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(EchoTheme.parchment)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color(hex: 0xD9CBB8), lineWidth: 1)
                )

                // Bottom cassette capstan bridge
                HStack {
                    screwDot
                    Spacer()
                    HStack(spacing: 16) {
                        Circle()
                            .fill(EchoTheme.espressoDeep)
                            .frame(width: 10, height: 10)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(EchoTheme.espressoDeep)
                            .frame(width: 9, height: 9)
                        Text(isOnDeviceSpeech
                             ? L("ON-DEVICE SPEECH", "端侧离线语音识别", lang: language)
                             : L("100% LOCAL AUDIO", "100% 本地录音", lang: language))
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundColor(EchoTheme.stoneDim)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(EchoTheme.espressoDeep)
                            .frame(width: 9, height: 9)
                        Circle()
                            .fill(EchoTheme.espressoDeep)
                            .frame(width: 10, height: 10)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color(hex: 0x2B2521))
                    )
                    Spacer()
                    screwDot
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x332B26), Color(hex: 0x231E1B)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(isRecording ? EchoTheme.amber.opacity(0.85) : EchoTheme.walnutBorder, lineWidth: isRecording ? 1.5 : 1)
            )
            .shadow(color: Color.black.opacity(0.45), radius: 14, x: 0, y: 8)
        }
    }

    private var screwDot: some View {
        Circle()
            .fill(Color(hex: 0x1A1614))
            .frame(width: 9, height: 9)
            .overlay(
                Rectangle()
                    .fill(Color(hex: 0x4E443D))
                    .frame(width: 5, height: 1)
                    .rotationEffect(.degrees(35))
            )
    }
}

// MARK: - Vintage Cassette Tape Card (Archive Shelf)

struct VintageCassetteCardView: View {
    let entry: JournalEntry
    let language: AppLanguage
    let isCurrentlyPlaying: Bool
    let playbackProgress: Double
    let onTogglePlay: () -> Void
    let onToggleFavorite: () -> Void
    let onOpenDetail: () -> Void

    private var dateLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = language == .en ? "MMM d • HH:mm" : "M月d日 • HH:mm"
        return formatter.string(from: entry.createdAt)
    }

    var body: some View {
        Button(action: onOpenDetail) {
            VStack(spacing: 0) {
                // Top colored cassette spine bar
                HStack(spacing: 8) {
                    Image(systemName: entry.mood.sfSymbol)
                        .font(.system(size: 11, weight: .bold))
                    Text(entry.mood.title.value(language).uppercased())
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .tracking(0.8)
                    Text("•")
                        .opacity(0.6)
                    Text(entry.tapeCatalogCode)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .opacity(0.9)

                    Spacer()

                    Text(dateLabel)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .opacity(0.92)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(entry.mood.accentColor)

                // Parchment card body
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(entry.title)
                                .font(.system(size: 16, weight: .bold, design: .serif))
                                .foregroundColor(EchoTheme.parchmentInk)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)

                            if entry.isDemoSeed {
                                Text(L("Sample Tape", "示例磁带", lang: language))
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .foregroundColor(entry.mood.accentColor)
                            }
                        }

                        Spacer()

                        Button(action: onToggleFavorite) {
                            Image(systemName: entry.isFavorite ? "heart.fill" : "heart")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(entry.isFavorite ? EchoTheme.coral : EchoTheme.parchmentSubtle)
                                .padding(6)
                        }
                        .buttonStyle(.plain)
                    }

                    // Transcript preview
                    Text(entry.transcript)
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundColor(EchoTheme.parchmentInk.opacity(0.82))
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)

                    // Mini Cassette Window Player Strip
                    HStack(spacing: 10) {
                        Button(action: onTogglePlay) {
                            ZStack {
                                Circle()
                                    .fill(EchoTheme.espresso)
                                    .frame(width: 34, height: 34)
                                Image(systemName: isCurrentlyPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(EchoTheme.parchment)
                                    .offset(x: isCurrentlyPlaying ? 0 : 1)
                            }
                        }
                        .buttonStyle(.plain)

                        TapeReelView(
                            accentColor: entry.mood.accentColor,
                            isSpinning: isCurrentlyPlaying,
                            tapeFullness: 0.65,
                            diameter: 28,
                            speedMultiplier: 1.2
                        )

                        MiniWaveformStrip(
                            samples: entry.waveformSamples,
                            progress: isCurrentlyPlaying ? playbackProgress : 0.0,
                            activeColor: entry.mood.accentColor
                        )
                        .frame(height: 24)

                        Text(entry.formattedDuration)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(EchoTheme.parchmentSubtle)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(EchoTheme.parchmentWarm)
                    )

                    // Extracted theme tags
                    HStack(spacing: 6) {
                        ForEach(entry.tags.prefix(3), id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(EchoTheme.parchmentInk.opacity(0.85))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(entry.mood.accentColor.opacity(0.16))
                                )
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(EchoTheme.parchmentSubtle)
                    }
                }
                .padding(14)
                .background(EchoTheme.parchment)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isCurrentlyPlaying ? entry.mood.accentColor : Color(hex: 0x3D352E), lineWidth: isCurrentlyPlaying ? 2 : 1)
            )
            .shadow(color: Color.black.opacity(0.32), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
    }
}

struct MiniWaveformStrip: View {
    let samples: [Double]
    let progress: Double
    let activeColor: Color

    var body: some View {
        Canvas { context, size in
            let count = max(1, samples.count)
            let spacing = size.width / CGFloat(count)
            let barW = max(2.0, spacing * 0.52)
            let midY = size.height / 2.0

            for idx in 0..<count {
                let value = max(0.14, min(1.0, samples[idx]))
                let h = max(3.5, CGFloat(value) * (size.height * 0.90))
                let x = (CGFloat(idx) + 0.5) * spacing - (barW / 2.0)
                let rect = CGRect(x: x, y: midY - h / 2.0, width: barW, height: h)
                let ratio = Double(idx) / Double(count)
                let played = progress > 0 && ratio <= progress
                let color = played ? activeColor : EchoTheme.parchmentInk.opacity(0.28)
                context.fill(Path(roundedRect: rect, cornerRadius: barW / 2.0), with: .color(color))
            }
        }
    }
}

// MARK: - Flowing Pill Cloud Layout (iOS 16 Layout Protocol)

struct FlowTagLayout: Layout {
    var horizontalSpacing: CGFloat = 8
    var verticalSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += rowHeight + verticalSpacing
                rowHeight = 0
            }
            currentX += size.width + horizontalSpacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: currentY + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX: CGFloat = bounds.minX
        var currentY: CGFloat = bounds.minY
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if currentX + size.width > bounds.maxX && currentX > bounds.minX {
                currentX = bounds.minX
                currentY += rowHeight + verticalSpacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: currentX, y: currentY), proposal: ProposedViewSize(size))
            currentX += size.width + horizontalSpacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
