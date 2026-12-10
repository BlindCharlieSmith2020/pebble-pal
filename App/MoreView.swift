// SPDX-License-Identifier: GPL-2.0-or-later

import SwiftUI
import PebblePalCore

struct MoreView: View {
    @EnvironmentObject var battery: BatteryTracker
    @AppStorage("hapticsEnabled") private var haptics = true

    var body: some View {
        NavigationStack {
            List {
                Section("Speaker battery guess") {
                    Text(battery.estimate.spokenSummary)
                    Button {
                        Haptics.success()
                        battery.markFull()
                        Speak.announce("Okay. Counting from fully charged.")
                    } label: {
                        Label("Mark speaker as fully charged", systemImage: "battery.100")
                    }
                    if battery.estimate.isTracking {
                        Button(role: .destructive) {
                            Haptics.tap()
                            battery.stopTracking()
                        } label: {
                            Label("Stop tracking", systemImage: "xmark.circle")
                        }
                    }
                    Picker("Full battery lasts about", selection: Binding(
                        get: { battery.estimate.ratedHours },
                        set: { battery.setRatedHours($0) }
                    )) {
                        ForEach([3.0, 4.0, 5.0, 6.0, 8.0, 10.0, 12.0], id: \.self) { h in
                            Text("\(Int(h)) hours").tag(h)
                        }
                    }
                }
                Section("Feedback") {
                    Toggle("Haptics on buttons", isOn: $haptics)
                }
                Section("What this app can and can't do") {
                    Text("Can: show which speaker is playing, change the volume, play your own audio with an equaliser, handle the speaker's play, pause, next and previous buttons while this app is playing, and guess the battery from play time.")
                    Text("Can't: read the speaker's real battery level, change its lights or its own sound modes, or update its firmware. iOS doesn't give apps those things for ordinary Bluetooth speakers, and this app only uses features Apple makes public.")
                    Text("Can't: change the sound of other apps such as Apple Music, Podcasts or YouTube, or play protected songs that are not downloaded to your device.")
                }
                Section("Tips") {
                    Text("Volume has two layers: the volume on your iPhone and the volume on the speaker's own buttons. If it is too quiet at full volume here, try the speaker's volume button.")
                    Text("Your files are kept in the Pebble Pal folder in the Files app, under On My iPhone.")
                }
                Section("About") {
                    Text("Pebble Pal \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""). Free software under the GNU General Public License, version 2 or later. Not made or endorsed by Creative Technology. Product names belong to their owners.")
                }
            }
            .navigationTitle("More")
        }
    }
}
