import SwiftUI
import AVFoundation

@main
struct BingrApp: App {
    @StateObject private var watchlist = WatchlistStore()
    @StateObject private var adBlocker = AdBlocker.shared

    init() {
        configureAudioSession()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(watchlist)
                .environmentObject(adBlocker)
                .preferredColorScheme(.dark)
        }
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay])
            try session.setActive(true)
        } catch {
            print("[Bingr] AudioSession error: \(error)")
        }
    }
}
