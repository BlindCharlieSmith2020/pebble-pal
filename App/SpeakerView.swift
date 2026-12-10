// SPDX-License-Identifier: GPL-2.0-or-later

import SwiftUI

struct SpeakerView: View {
    @EnvironmentObject var route: RouteMonitor
    @EnvironmentObject var player: PlayerEngine
    @EnvironmentObject var tones: ToneTester

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    statusCard
                    chooser
                    VolumeSection()
                    speakerCheck
                }
                .padding()
            }
            .navigationTitle("Speaker")
            .onAppear { route.refresh() }
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("Where sound is going")
            Text(route.summary)
                .font(.title3)
            if route.isBluetoothOutput && route.looksLikeCreative {
                Text("This looks like your Creative speaker.")
                    .font(.body)
            }
            Button {
                Haptics.light()
                route.refresh()
                Speak.announce(route.summary)
            } label: {
                Label("Check again", systemImage: "arrow.clockwise")
            }
            .buttonStyle(BigButtonStyle(prominent: false))
        }
        .accessibilityElement(children: .contain)
    }

    private var chooser: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("Choose a speaker")
            RoutePicker()
                .frame(maxWidth: .infinity, minHeight: 64)
                .overlay(
                    RoundedRectangle(cornerRadius: 16).stroke(Color.accentColor, lineWidth: 2)
                        .overlay(Label("Choose speaker", systemImage: "airplayaudio").font(.title3.weight(.semibold)).foregroundStyle(Color.accentColor))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                )
            Text("If your speaker is not in the list, turn it on, hold its Bluetooth button until it is ready to pair, then pair it in Settings, Bluetooth. After that it appears here.")
                .font(.callout)
        }
    }

    private var speakerCheck: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("Speaker check")
            Text("Plays a short beep so you can tell the speaker is working. Left is a lower beep, right is a higher beep.")
                .font(.callout)
            HStack(spacing: 12) {
                checkButton("Left", .left)
                checkButton("Both", .both)
                checkButton("Right", .right)
            }
        }
    }

    private func checkButton(_ title: String, _ side: ToneTester.Side) -> some View {
        Button {
            Haptics.tap()
            player.pause()
            tones.play(side)
        } label: {
            Text(title)
        }
        .buttonStyle(BigButtonStyle())
        .accessibilityLabel("Play \(title.lowercased()) beep")
    }
}
