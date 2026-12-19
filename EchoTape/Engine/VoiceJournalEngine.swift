import AVFoundation
import Combine
import Foundation
import Speech

@MainActor
final class VoiceJournalEngine: NSObject, ObservableObject {
    // Recording State
    @Published var isRecording: Bool = false
    @Published var elapsedSeconds: Double = 0.0
    @Published var liveTranscript: String = ""
    @Published var audioLevels: [Double] = Array(repeating: 0.14, count: 42)
    @Published var currentMeterLevel: Double = 0.0
    @Published var lastRecordedFileName: String? = nil
    @Published var lastRecordedDuration: Double = 0.0
    @Published var lastWaveformSnapshot: [Double] = []
    @Published var statusNotice: LocalizedText? = nil
    @Published var isOnDeviceRecognitionActive: Bool = false
    @Published var micPermissionDenied: Bool = false

    // Playback State
    @Published var playingEntryID: UUID? = nil
    @Published var isPlaying: Bool = false
    @Published var playbackProgress: Double = 0.0
    @Published var playbackElapsed: Double = 0.0
    @Published var playbackDuration: Double = 0.0
    @Published var isSimulatedDemoPlayback: Bool = false

    private var audioRecorder: AVAudioRecorder?
    private var audioPlayer: AVAudioPlayer?
    private var meterTimer: Timer?
    private var playbackTimer: Timer?

    private var audioEngine: AVAudioEngine?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var speechRecognizer: SFSpeechRecognizer?

    private var activeRecordingFileName: String?
    private var recordedSamplesAccumulator: [Double] = []
    private var demoSimulationPhase: Double = 0.0

    override init() {
        super.init()
        ensureAudioDirectoryExists()
    }

    // MARK: - Storage Directory

    var audioDirectoryURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("EchoTapes", isDirectory: true)
    }

    private func ensureAudioDirectoryExists() {
        let url = audioDirectoryURL
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }

    func audioFileURL(for fileName: String) -> URL {
        audioDirectoryURL.appendingPathComponent(fileName)
    }

    func deleteAudioFile(named fileName: String?) {
        guard let name = fileName, !name.isEmpty else { return }
        let url = audioFileURL(for: name)
        try? FileManager.default.removeItem(at: url)
    }

    func totalAudioStorageBytes() -> Int64 {
        ensureAudioDirectoryExists()
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(at: audioDirectoryURL, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        var total: Int64 = 0
        for file in files {
            if let values = try? file.resourceValues(forKeys: [.fileSizeKey]),
               let size = values.fileSize {
                total += Int64(size)
            }
        }
        return total
    }

    // MARK: - Recording Flow (iOS 16 Compatible AVAudioSession + AVAudioRecorder + SFSpeechRecognizer)

    func startRecording(language: AppLanguage) {
        stopPlayback()
        statusNotice = nil
        micPermissionDenied = false

        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                if !granted {
                    self.micPermissionDenied = true
                    self.statusNotice = LocalizedText(
                        en: "Microphone access is off. You can still type or paste your journal note below.",
                        zh: "麦克风权限未开启。你仍可直接输入或编辑文字随笔并生成磁带。"
                    )
                    return
                }

                SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
                    Task { @MainActor [weak self] in
                        guard let self = self else { return }
                        let allowSpeech = (authStatus == .authorized)
                        if !allowSpeech {
                            self.statusNotice = LocalizedText(
                                en: "Recording voice audio locally. Enable Speech Recognition in Settings for live auto-transcripts.",
                                zh: "正在本地录制原声。可在系统设置开启语音识别以启用实时离线转写。"
                            )
                        }
                        self.beginRecordingSession(language: language, enableLiveSpeech: allowSpeech)
                    }
                }
            }
        }
    }

    private func beginRecordingSession(language: AppLanguage, enableLiveSpeech: Bool) {
        ensureAudioDirectoryExists()

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(
                .playAndRecord,
                mode: .measurement,
                options: [.defaultToSpeaker, .allowBluetooth]
            )
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            statusNotice = LocalizedText(
                en: "Audio session unavailable on this simulator. You can still type your journal note directly.",
                zh: "当前设备/模拟器无法启动音频会话，你仍可直接输入随笔内容。"
            )
            return
        }

        let fileName = "tape_\(UUID().uuidString.prefix(12)).m4a"
        let fileURL = audioFileURL(for: fileName)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            let recorder = try AVAudioRecorder(url: fileURL, settings: settings)
            recorder.delegate = self
            recorder.isMeteringEnabled = true
            recorder.prepareToRecord()
            guard recorder.record() else {
                throw NSError(domain: "EchoTape", code: -1, userInfo: nil)
            }
            self.audioRecorder = recorder
            self.activeRecordingFileName = fileName
            self.lastRecordedFileName = fileName
            self.elapsedSeconds = 0.0
            self.lastRecordedDuration = 0.0
            self.recordedSamplesAccumulator = []
            self.audioLevels = Array(repeating: 0.14, count: 42)
            self.isRecording = true

            if enableLiveSpeech {
                startLiveSpeechRecognition(language: language)
            }

            startMeteringTimer()
        } catch {
            statusNotice = LocalizedText(
                en: "Couldn't start microphone recorder here—type your thoughts directly in the deck below.",
                zh: "当前环境暂不支持录音，你可以直接在下方输入此刻的想法。"
            )
        }
    }

    private func startLiveSpeechRecognition(language: AppLanguage) {
        stopLiveSpeechRecognition()

        let locale = Locale(identifier: language.speechLocaleIdentifier)
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else {
            isOnDeviceRecognitionActive = false
            return
        }
        self.speechRecognizer = recognizer

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
            isOnDeviceRecognitionActive = true
        } else {
            isOnDeviceRecognitionActive = false
        }
        self.recognitionRequest = request

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0 && format.channelCount > 0 else {
            return
        }

        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak request] buffer, _ in
            request?.append(buffer)
        }

        do {
            engine.prepare()
            try engine.start()
            self.audioEngine = engine
        } catch {
            inputNode.removeTap(onBus: 0)
            self.audioEngine = nil
            return
        }

        let baseExistingText = liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines)

        self.recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                if let result = result {
                    let spoken = result.bestTranscription.formattedString
                    if !spoken.isEmpty {
                        if baseExistingText.isEmpty {
                            self.liveTranscript = spoken
                        } else {
                            self.liveTranscript = baseExistingText + " " + spoken
                        }
                    }
                }
                if error != nil {
                    self.stopLiveSpeechRecognition()
                }
            }
        }
    }

    private func stopLiveSpeechRecognition() {
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil

        if let engine = audioEngine {
            if engine.isRunning {
                engine.stop()
            }
            engine.inputNode.removeTap(onBus: 0)
            audioEngine = nil
        }
    }

    private func startMeteringTimer() {
        meterTimer?.invalidate()
        let timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickRecordingMeter()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        meterTimer = timer
    }

    private func tickRecordingMeter() {
        guard isRecording, let recorder = audioRecorder else { return }
        recorder.updateMeters()
        let powerDB = Double(recorder.averagePower(forChannel: 0))
        // Normalize [-54 dB, -2 dB] -> [0.10, 1.0]
        let clamped = max(-54.0, min(-2.0, powerDB))
        let normalized = (clamped + 54.0) / 52.0
        let smoothLevel = max(0.10, min(1.0, pow(normalized, 0.85)))

        currentMeterLevel = smoothLevel
        elapsedSeconds = recorder.currentTime

        if audioLevels.count >= 42 {
            audioLevels.removeFirst()
        }
        audioLevels.append(smoothLevel)

        // Downsample at ~12Hz for saved cassette waveform strip
        if Int(elapsedSeconds * 60.0) % 5 == 0 {
            recordedSamplesAccumulator.append(smoothLevel)
        }
    }

    func stopRecording(language: AppLanguage) {
        guard isRecording else { return }

        meterTimer?.invalidate()
        meterTimer = nil

        let finalDuration = max(1.0, audioRecorder?.currentTime ?? elapsedSeconds)
        audioRecorder?.stop()
        audioRecorder = nil

        stopLiveSpeechRecognition()

        isRecording = false
        currentMeterLevel = 0.0
        lastRecordedDuration = finalDuration
        lastWaveformSnapshot = compressWaveform(recordedSamplesAccumulator, targetCount: 34)

        let savedName = activeRecordingFileName
        activeRecordingFileName = nil

        // Fallback URL transcription if live buffer tap produced empty transcript
        if liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           let fileName = savedName,
           SFSpeechRecognizer.authorizationStatus() == .authorized {
            transcribeSavedFile(fileName: fileName, language: language)
        }

        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func transcribeSavedFile(fileName: String, language: AppLanguage) {
        let url = audioFileURL(for: fileName)
        let locale = Locale(identifier: language.speechLocaleIdentifier)
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else { return }

        let request = SFSpeechURLRecognitionRequest(url: url)
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        recognizer.recognitionTask(with: request) { [weak self] result, _ in
            Task { @MainActor [weak self] in
                guard let self = self, let result = result, result.isFinal else { return }
                let text = result.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty && self.liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    self.liveTranscript = text
                }
            }
        }
    }

    func resetDraftRecording(discardAudioFile: Bool = false) {
        if isRecording {
            stopRecording(language: .en)
        }
        if discardAudioFile, let fileName = lastRecordedFileName {
            deleteAudioFile(named: fileName)
        }
        liveTranscript = ""
        elapsedSeconds = 0.0
        lastRecordedDuration = 0.0
        lastRecordedFileName = nil
        lastWaveformSnapshot = []
        audioLevels = Array(repeating: 0.14, count: 42)
        statusNotice = nil
    }

    private func compressWaveform(_ samples: [Double], targetCount: Int) -> [Double] {
        guard !samples.isEmpty else {
            return JournalEntry.generateWaveform(seed: Int(Date().timeIntervalSince1970) % 97, count: targetCount)
        }
        if samples.count <= targetCount {
            var padded = samples
            while padded.count < targetCount {
                padded.append(0.16)
            }
            return padded
        }
        var result: [Double] = []
        result.reserveCapacity(targetCount)
        let strideSize = Double(samples.count) / Double(targetCount)
        for i in 0..<targetCount {
            let start = Int(Double(i) * strideSize)
            let end = min(samples.count, max(start + 1, Int(Double(i + 1) * strideSize)))
            let slice = samples[start..<end]
            let avg = slice.reduce(0.0, +) / Double(slice.count)
            result.append(max(0.12, min(1.0, avg)))
        }
        return result
    }

    // MARK: - Playback Flow (Real AVAudioPlayer + Graceful Demo Cassette Preview)

    func togglePlayback(for entry: JournalEntry) {
        if isRecording { return }

        if playingEntryID == entry.id {
            if isPlaying {
                pausePlayback()
            } else {
                resumePlayback()
            }
            return
        }

        stopPlayback()

        if let fileName = entry.audioFileName {
            let url = audioFileURL(for: fileName)
            if FileManager.default.fileExists(atPath: url.path) {
                startRealAudioPlayback(entry: entry, url: url)
                return
            }
        }

        // Demo entry or text-only cassette: run smooth tactile analog reel preview
        startDemoPreviewPlayback(entry: entry)
    }

    private func startRealAudioPlayback(entry: JournalEntry, url: URL) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)

            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            player.prepareToPlay()
            player.play()

            self.audioPlayer = player
            self.playingEntryID = entry.id
            self.isPlaying = true
            self.isSimulatedDemoPlayback = false
            self.playbackDuration = max(0.5, player.duration)
            self.playbackElapsed = 0.0
            self.playbackProgress = 0.0
            startPlaybackTimer()
        } catch {
            startDemoPreviewPlayback(entry: entry)
        }
    }

    private func startDemoPreviewPlayback(entry: JournalEntry) {
        self.audioPlayer = nil
        self.playingEntryID = entry.id
        self.isPlaying = true
        self.isSimulatedDemoPlayback = true
        self.playbackDuration = max(8.0, min(18.0, entry.durationSeconds))
        self.playbackElapsed = 0.0
        self.playbackProgress = 0.0
        self.demoSimulationPhase = 0.0
        startPlaybackTimer()
    }

    private func pausePlayback() {
        audioPlayer?.pause()
        isPlaying = false
        playbackTimer?.invalidate()
        playbackTimer = nil
    }

    private func resumePlayback() {
        if let player = audioPlayer {
            player.play()
        }
        isPlaying = true
        startPlaybackTimer()
    }

    func stopPlayback() {
        playbackTimer?.invalidate()
        playbackTimer = nil
        audioPlayer?.stop()
        audioPlayer = nil
        playingEntryID = nil
        isPlaying = false
        isSimulatedDemoPlayback = false
        playbackProgress = 0.0
        playbackElapsed = 0.0
        playbackDuration = 0.0
    }

    private func startPlaybackTimer() {
        playbackTimer?.invalidate()
        let timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickPlayback()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        playbackTimer = timer
    }

    private func tickPlayback() {
        guard isPlaying else { return }
        if let player = audioPlayer {
            let dur = max(0.1, player.duration)
            playbackDuration = dur
            playbackElapsed = player.currentTime
            playbackProgress = min(1.0, max(0.0, player.currentTime / dur))
        } else if isSimulatedDemoPlayback {
            playbackElapsed += 1.0 / 30.0
            demoSimulationPhase += 0.12
            if playbackElapsed >= playbackDuration {
                stopPlayback()
            } else {
                playbackProgress = min(1.0, playbackElapsed / max(1.0, playbackDuration))
            }
        }
    }
}

extension VoiceJournalEngine: AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            self?.stopPlayback()
        }
    }

    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            if !flag && self.isRecording {
                self.isRecording = false
            }
        }
    }
}
