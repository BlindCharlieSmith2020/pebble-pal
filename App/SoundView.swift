// SPDX-License-Identifier: GPL-2.0-or-later

import SwiftUI
import PebblePalCore

struct SoundView: View {
    @EnvironmentObject var player: PlayerEngine
    @State private var showBands = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("These change the sound of what you play in this app. They can't change other apps, because iOS doesn't allow it.")
                }
                Section("Presets") {
                    ForEach(SoundPreset.allCases) { p in
                        Button {
                            Haptics.select()
                            player.apply(preset: p)
                            Speak.announce("\(p.title) sound on.")
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.title).font(.headline)
                                    Text(p.summary).font(.subheadline)
                                }
                                Spacer()
                                if player.preset == p { Image(systemName: "checkmark.circle.fill") }
                            }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(p.title). \(p.summary)")
                        .accessibilityAddTraits(player.preset == p ? [.isButton, .isSelected] : .isButton)
                    }
                    if player.preset == nil {
                        Text("Custom sound, set with the sliders below.")
                    }
                }
                Section("Fine tuning") {
                    DisclosureGroup("Ten band equaliser", isExpanded: $showBands) {
                        ForEach(0..<SoundPreset.frequencies.count, id: \.self) { i in
                            VStack(alignment: .leading) {
                                Text("\(SoundPreset.bandName(i)): \(SoundPreset.spokenGain(player.bandGains[i]))")
                                    .accessibilityHidden(true)
                                Slider(
                                    value: Binding(
                                        get: { Double(player.bandGains[i]) },
                                        set: { newValue in
                                            let g = Float(newValue.rounded())
                                            if g != player.bandGains[i] {
                                                Haptics.select()
                                                player.setBand(i, gain: g)
                                            }
                                        }
                                    ),
                                    in: Double(SoundPreset.minGain)...Double(SoundPreset.maxGain),
                                    step: 1
                                )
                                .accessibilityLabel(SoundPreset.bandName(i))
                                .accessibilityValue(SoundPreset.spokenGain(player.bandGains[i]))
                            }
                        }
                    }
                    Button {
                        Haptics.tap()
                        player.apply(preset: .flat)
                        Speak.announce("Reset to flat.")
                    } label: {
                        Label("Reset to flat", systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .navigationTitle("Sound")
        }
    }
}
