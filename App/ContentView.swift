// SPDX-License-Identifier: GPL-2.0-or-later

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            SpeakerView()
                .tabItem { Label("Speaker", systemImage: "hifispeaker.fill") }
            PlayerView()
                .tabItem { Label("Player", systemImage: "play.circle.fill") }
            SoundView()
                .tabItem { Label("Sound", systemImage: "slider.horizontal.3") }
            MoreView()
                .tabItem { Label("More", systemImage: "ellipsis.circle.fill") }
        }
    }
}
