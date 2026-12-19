import SwiftUI

@main
struct EchoTapeApp: App {
    @StateObject private var journalStore = JournalStore()
    @StateObject private var voiceEngine = VoiceJournalEngine()
    @StateObject private var storeManager = StoreManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(journalStore)
                .environmentObject(voiceEngine)
                .environmentObject(storeManager)
        }
    }
}
