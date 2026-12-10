// SPDX-License-Identifier: GPL-2.0-or-later

import SwiftUI
import AVKit
import AVFoundation
import MediaPlayer

/// The system speaker chooser. Wrapped so VoiceOver can find and activate it as one button.
final class AccessibleRoutePickerView: AVRoutePickerView {
    override var isAccessibilityElement: Bool {
        get { true }
        set {}
    }
    override var accessibilityLabel: String? {
        get { "Choose speaker" }
        set {}
    }
    override var accessibilityHint: String? {
        get { "Opens the list of speakers and headphones you can play through." }
        set {}
    }
    override var accessibilityTraits: UIAccessibilityTraits {
        get { .button }
        set {}
    }
    override func accessibilityActivate() -> Bool {
        Haptics.tap()
        for case let button as UIButton in subviews {
            button.sendActions(for: .touchUpInside)
            return true
        }
        return false
    }
}

struct RoutePicker: UIViewRepresentable {
    func makeUIView(context: Context) -> AccessibleRoutePickerView {
        let v = AccessibleRoutePickerView()
        v.prioritizesVideoDevices = false
        return v
    }
    func updateUIView(_ uiView: AccessibleRoutePickerView, context: Context) {}
}

/// Holds the system volume slider so big buttons can move it. Setting the system volume
/// is done through the slider inside MPVolumeView, the public way to do it.
final class VolumeBridge {
    static let shared = VolumeBridge()
    weak var view: MPVolumeView?

    var slider: UISlider? { view?.subviews.compactMap { $0 as? UISlider }.first }

    func nudge(by delta: Float) {
        guard let s = slider else { return }
        let target = min(1, max(0, AVAudioSession.sharedInstance().outputVolume + delta))
        DispatchQueue.main.async { s.value = target }
    }

    func set(_ value: Float) {
        guard let s = slider else { return }
        DispatchQueue.main.async { s.value = min(1, max(0, value)) }
    }
}

struct SystemVolumeSlider: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let v = MPVolumeView(frame: .zero)
        v.showsRouteButton = false
        VolumeBridge.shared.view = v
        return v
    }
    func updateUIView(_ uiView: MPVolumeView, context: Context) {
        VolumeBridge.shared.view = uiView
    }
}

/// Apple's picker for songs and podcast episodes in the Music library.
struct MusicPicker: UIViewControllerRepresentable {
    var onPick: (MPMediaItemCollection) -> Void
    var onCancel: () -> Void

    func makeUIViewController(context: Context) -> MPMediaPickerController {
        let p = MPMediaPickerController(mediaTypes: .anyAudio)
        p.allowsPickingMultipleItems = true
        p.showsCloudItems = false
        p.prompt = "Choose songs or podcast episodes"
        p.delegate = context.coordinator
        return p
    }

    func updateUIViewController(_ uiViewController: MPMediaPickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, MPMediaPickerControllerDelegate {
        let parent: MusicPicker
        init(_ parent: MusicPicker) { self.parent = parent }
        func mediaPicker(_ mediaPicker: MPMediaPickerController, didPickMediaItems mediaItemCollection: MPMediaItemCollection) {
            parent.onPick(mediaItemCollection)
        }
        func mediaPickerDidCancel(_ mediaPicker: MPMediaPickerController) {
            parent.onCancel()
        }
    }
}
