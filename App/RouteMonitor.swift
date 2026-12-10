// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation
import AVFoundation

/// Watches where iOS is sending audio and the system volume.
final class RouteMonitor: ObservableObject {
    @Published private(set) var outputName: String = "Unknown"
    @Published private(set) var portKind: String = "Unknown"
    @Published private(set) var isBluetoothOutput = false
    @Published private(set) var isBuiltIn = true
    @Published private(set) var volume: Float = 0.5

    private var volumeObservation: NSKeyValueObservation?

    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        refresh()
        NotificationCenter.default.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            self?.routeChanged(note)
        }
        volumeObservation = session.observe(\.outputVolume, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async { self?.volume = AVAudioSession.sharedInstance().outputVolume }
        }
    }

    func refresh() {
        let session = AVAudioSession.sharedInstance()
        volume = session.outputVolume
        guard let out = session.currentRoute.outputs.first else {
            outputName = "Nothing"
            portKind = "No output"
            isBluetoothOutput = false
            isBuiltIn = false
            return
        }
        outputName = out.portName
        switch out.portType {
        case .bluetoothA2DP: portKind = "Bluetooth speaker or headphones"; isBluetoothOutput = true; isBuiltIn = false
        case .bluetoothLE: portKind = "Bluetooth LE audio"; isBluetoothOutput = true; isBuiltIn = false
        case .bluetoothHFP: portKind = "Bluetooth, phone-call quality"; isBluetoothOutput = true; isBuiltIn = false
        case .builtInSpeaker: portKind = "This device's speaker"; isBluetoothOutput = false; isBuiltIn = true
        case .builtInReceiver: portKind = "This device's earpiece"; isBluetoothOutput = false; isBuiltIn = true
        case .headphones: portKind = "Wired headphones"; isBluetoothOutput = false; isBuiltIn = false
        case .airPlay: portKind = "AirPlay"; isBluetoothOutput = false; isBuiltIn = false
        case .usbAudio: portKind = "USB audio"; isBluetoothOutput = false; isBuiltIn = false
        case .HDMI: portKind = "HDMI"; isBluetoothOutput = false; isBuiltIn = false
        default: portKind = out.portType.rawValue; isBluetoothOutput = false; isBuiltIn = false
        }
    }

    /// True when the output name looks like a Creative speaker. Only a guess from the name.
    var looksLikeCreative: Bool {
        let n = outputName.lowercased()
        return n.contains("creative") || n.contains("stage") || n.contains("pebble")
    }

    var summary: String {
        if isBluetoothOutput {
            return "Connected over Bluetooth to \(outputName)."
        }
        if isBuiltIn { return "Playing through this device's own speaker. Your Bluetooth speaker is not connected or not chosen." }
        return "Playing through \(outputName), \(portKind)."
    }

    var volumePercent: Int { Int((volume * 100).rounded()) }

    private func routeChanged(_ note: Notification) {
        let before = outputName
        refresh()
        guard outputName != before else { return }
        let reason = (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt).flatMap { AVAudioSession.RouteChangeReason(rawValue: $0) }
        if reason == .oldDeviceUnavailable {
            Haptics.warning()
            Speak.announce("\(before) disconnected. Now using \(outputName).")
        } else if reason == .newDeviceAvailable {
            Haptics.success()
            Speak.announce("Now playing through \(outputName).")
        }
    }
}
