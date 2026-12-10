// SPDX-License-Identifier: GPL-2.0-or-later

import SwiftUI
import AVFoundation

@main
struct PebblePalApp: App {
    @StateObject private var route = RouteMonitor()
    @StateObject private var player = PlayerEngine()
    @StateObject private var library = LibraryStore()
    @StateObject private var battery = BatteryTracker()
    @StateObject private var tones = ToneTester()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(route)
                .environmentObject(player)
                .environmentObject(library)
                .environmentObject(battery)
                .environmentObject(tones)
                .onAppear {
                    player.onPlayingTick = { [weak route, weak battery] seconds in
                        if route?.isBluetoothOutput == true { battery?.add(seconds: seconds) }
                    }
                }
        }
    }
}
