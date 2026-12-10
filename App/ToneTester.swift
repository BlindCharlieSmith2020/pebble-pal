// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation
import AVFoundation

/// Plays short test tones on the left, right or both sides, so you can check the speaker.
final class ToneTester: ObservableObject {
    enum Side { case left, right, both }

    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!

    init() {
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
    }

    func play(_ side: Side) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)
        node.stop()
        switch side {
        case .left: node.pan = -1
        case .right: node.pan = 1
        case .both: node.pan = 0
        }
        let freq: Double = side == .left ? 400 : (side == .right ? 600 : 500)
        guard let buffer = makeTone(frequency: freq, seconds: 1.2) else { return }
        if !engine.isRunning { try? engine.start() }
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        node.play()
    }

    private func makeTone(frequency: Double, seconds: Double) -> AVAudioPCMBuffer? {
        let rate = format.sampleRate
        let frames = AVAudioFrameCount(rate * seconds)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames
        let fade = rate * 0.05
        for i in 0..<Int(frames) {
            let t = Double(i)
            var gain = 0.3
            if t < fade { gain *= t / fade }
            let fromEnd = Double(frames) - t
            if fromEnd < fade { gain *= fromEnd / fade }
            data[i] = Float(sin(2 * Double.pi * frequency * t / rate) * gain)
        }
        return buffer
    }
}
