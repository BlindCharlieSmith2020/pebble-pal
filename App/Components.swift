// SPDX-License-Identifier: GPL-2.0-or-later

import SwiftUI

struct BigButtonStyle: ButtonStyle {
    var prominent: Bool = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 64)
            .padding(.horizontal, 12)
            .foregroundStyle(prominent ? Color.white : Color.accentColor)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(prominent ? Color.accentColor : Color.accentColor.opacity(0.15))
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.title2.bold())
            .accessibilityAddTraits(.isHeader)
    }
}

struct VolumeSection: View {
    @EnvironmentObject var route: RouteMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("Volume")
            Text("Volume \(route.volumePercent) percent")
                .font(.title3)
                .accessibilityLabel("Volume is \(route.volumePercent) percent")
            HStack(spacing: 12) {
                Button {
                    Haptics.tap()
                    VolumeBridge.shared.nudge(by: -0.0625)
                } label: {
                    Label("Quieter", systemImage: "speaker.minus.fill")
                }
                .buttonStyle(BigButtonStyle())
                .accessibilityLabel("Volume down")
                Button {
                    Haptics.tap()
                    VolumeBridge.shared.nudge(by: 0.0625)
                } label: {
                    Label("Louder", systemImage: "speaker.plus.fill")
                }
                .buttonStyle(BigButtonStyle())
                .accessibilityLabel("Volume up")
            }
            SystemVolumeSlider()
                .frame(height: 44)
                .accessibilityLabel("Volume slider")
        }
    }
}
