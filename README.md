# EchoTape · 回声磁带

**100% On-Device Offline Voice Mood Journal for iOS 16+ (Bilingual English / 简体中文)**

EchoTape turns 30–60 second spoken thoughts into tactile vintage cassette tapes, color-coded monthly mood spectrums, and shareable 35mm retro film cards — running **100% privately on your iPhone** with zero servers, zero accounts, and zero API costs.

## Highlights
- **Warm Analog Cassette Studio**: Deep espresso charcoal, warm parchment paper labels, burnished amber accents, and 60fps spinning dual tape reels.
- **Instant Bilingual Switch (`EN / 中`)**: Top-bar toggle immediately switches UI copy, local analysis, and `SFSpeechRecognizer` locale (`en-US` ↔ `zh-CN`).
- **100% On-Device Voice & NLP Engine**:
  - `AVAudioRecorder` saves private `.m4a` clips in app Documents with 60fps real-time `averagePower(forChannel: 0)` fluid waveform visualization.
  - `SFSpeechRecognizer` performs live on-device speech-to-text (with seamless manual note fallback).
  - `NaturalLanguage` (`NLTagger` `.sentimentScore` & `.lexicalClass`) detects 6 moods (`Radiant 晴朗`, `Calm 平静`, `Reflective 沉思`, `Energized 燃动`, `Tender 柔软`, `Stormy 阴雨`), extracts 3 themes, and writes a compassionate local reflection.
  - `AVAudioPlayer` plays saved voice clips right from any cassette card.
- **5 Core Tabs**:
  1. **Record Deck (录音卡座)** — Rotating Daily Soul Prompts, analog cassette deck, fluid waveform, 1-tap recording, live transcript & mood override.
  2. **Tape Archive (磁带档案)** — Searchable, mood/favorite-filterable vintage cassette shelf with inline playback and detail editor.
  3. **Mood Spectrum (情绪光谱)** — Interactive monthly color calendar, mood distribution chart, recurring themes pill cloud, and on-device pattern insights.
  4. **Film Cards (胶片日签)** — 35mm Retro Film / Polaroid Mood Card Studio (`Kodak Warm 35mm`, `Midnight Cassette`, `Minimal Cream`) with iOS 16 `ImageRenderer` + `ShareLink` PNG export.
  5. **Vault & Pro (隐私保险箱与设置)** — `0 KB uploaded to servers` privacy badge, local Markdown & JSON archive export, StoreKit 2 `EchoTape Pro`, haptics/sound toggles, and demo data management.

## Automated iOS CI / TestFlight
- Bundle ID: `com.cindy.EchoTape`
- Team ID: `G52H23284U`
- Workflow: `.github/workflows/testflight.yml` (`macos-15`, Apple Cloud Signing, zero `.p12` / `.mobileprovision` needed).
