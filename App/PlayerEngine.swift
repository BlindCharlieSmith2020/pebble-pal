// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation
import AVFoundation
import MediaPlayer
import UIKit
import PebblePalCore

struct Track: Identifiable, Equatable {
    let id = UUID()
    var title: String
    var artist: String
    let url: URL
}

/// Plays local audio through AVAudioEngine with a ten-band equaliser.
final class PlayerEngine: ObservableObject {
    @Published private(set) var queue: [Track] = []
    @Published private(set) var currentIndex: Int?
    @Published private(set) var isPlaying = false
    @Published private(set) var position: Double = 0
    @Published private(set) var duration: Double = 0
    @Published private(set) var preset: SoundPreset? = .flat
    @Published private(set) var bandGains: [Float] = SoundPreset.flat.gains
    @Published private(set) var sleepRemaining: TimeInterval?
    @Published var message: String = ""

    /// Called about twice a second while audio is playing, with the seconds elapsed.
    var onPlayingTick: ((Double) -> Void)?

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let eq = AVAudioUnitEQ(numberOfBands: 10)
    private var file: AVAudioFile?
    private var startOffset: Double = 0
    private var generation = 0
    private var ticker: Timer?
    private var sleepDeadline: Date?
    private var lastTick = Date()

    init() {
        engine.attach(player)
        engine.attach(eq)
        for (i, band) in eq.bands.enumerated() {
            band.filterType = i == 0 ? .lowShelf : (i == 9 ? .highShelf : .parametric)
            band.frequency = SoundPreset.frequencies[i]
            band.bandwidth = 1.0
            band.bypass = false
        }
        applyEQ()
        setUpRemoteCommands()
        observeSystem()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.tick() }
    }

    var currentTrack: Track? {
        guard let i = currentIndex, queue.indices.contains(i) else { return nil }
        return queue[i]
    }

    // MARK: Queue and transport

    func setQueue(_ tracks: [Track], startAt index: Int) {
        queue = tracks
        play(index: index)
    }

    func append(_ tracks: [Track]) {
        let wasEmpty = queue.isEmpty
        queue.append(contentsOf: tracks)
        if wasEmpty, !queue.isEmpty { play(index: 0) }
    }

    func clearQueue() {
        stopPlayback()
        queue = []
        currentIndex = nil
        duration = 0
        position = 0
        file = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    func play(index: Int) {
        guard queue.indices.contains(index) else { return }
        let track = queue[index]
        do {
            let f = try AVAudioFile(forReading: track.url)
            try activateSession()
            file = f
            currentIndex = index
            duration = Double(f.length) / f.processingFormat.sampleRate
            configureGraph(format: f.processingFormat)
            startPlayback(from: 0)
            Speak.announce("Playing \(track.title)")
        } catch {
            message = "Could not play \(track.title). \(error.localizedDescription)"
            Haptics.warning()
            Speak.announce(message)
        }
    }

    func togglePlayPause() {
        if isPlaying { pause() } else { resume() }
    }

    func resume() {
        if file == nil {
            if !queue.isEmpty { play(index: currentIndex ?? 0) }
            return
        }
        do { try activateSession() } catch { message = "Could not start audio. \(error.localizedDescription)"; return }
        startPlayback(from: position >= duration - 0.5 ? 0 : position)
    }

    func pause() {
        guard isPlaying else { return }
        position = currentTime()
        generation += 1
        player.stop()
        isPlaying = false
        updateNowPlaying()
    }

    func seek(to seconds: Double) {
        guard file != nil else { return }
        let target = min(max(0, seconds), max(0, duration - 0.1))
        if isPlaying {
            startPlayback(from: target)
        } else {
            position = target
            updateNowPlaying()
        }
    }

    func skip(by seconds: Double) {
        seek(to: currentTime() + seconds)
    }

    func next() {
        guard let i = currentIndex else { return }
        if i + 1 < queue.count { play(index: i + 1) } else { finishQueue() }
    }

    func previous() {
        guard let i = currentIndex else { return }
        if currentTime() > 3 || i == 0 { seek(to: 0) } else { play(index: i - 1) }
    }

    // MARK: Equaliser

    func apply(preset p: SoundPreset) {
        preset = p
        bandGains = p.gains
        applyEQ()
    }

    func setBand(_ index: Int, gain: Float) {
        guard bandGains.indices.contains(index) else { return }
        bandGains[index] = SoundPreset.clamp(gain)
        preset = SoundPreset.matching(bandGains)
        applyEQ()
    }

    private func applyEQ() {
        for (i, band) in eq.bands.enumerated() where bandGains.indices.contains(i) {
            band.gain = bandGains[i]
        }
        eq.globalGain = SoundPreset.preamp(for: bandGains)
    }

    // MARK: Sleep timer

    func setSleepTimer(minutes: Int) {
        engine.mainMixerNode.outputVolume = 1
        if minutes <= 0 {
            sleepDeadline = nil
            sleepRemaining = nil
            Speak.announce("Sleep timer off.")
        } else {
            sleepDeadline = Date().addingTimeInterval(Double(minutes) * 60)
            sleepRemaining = Double(minutes) * 60
            Speak.announce("Sleep timer set for \(minutes) minutes. Sound fades out at the end.")
        }
    }

    // MARK: Internals

    private func activateSession() throws {
        let s = AVAudioSession.sharedInstance()
        try s.setCategory(.playback, mode: .default, options: [])
        try s.setActive(true)
    }

    private func configureGraph(format: AVAudioFormat) {
        generation += 1
        player.stop()
        engine.stop()
        engine.connect(player, to: eq, format: format)
        engine.connect(eq, to: engine.mainMixerNode, format: format)
        engine.prepare()
    }

    private func startPlayback(from seconds: Double) {
        guard let f = file else { return }
        generation += 1
        let gen = generation
        player.stop()
        let rate = f.processingFormat.sampleRate
        let startFrame = AVAudioFramePosition(max(0, min(seconds, duration)) * rate)
        let remaining = f.length - startFrame
        guard remaining > 0 else { trackFinished(); return }
        player.scheduleSegment(f, startingFrame: startFrame, frameCount: AVAudioFrameCount(remaining), at: nil, completionCallbackType: .dataPlayedBack) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self = self, self.generation == gen else { return }
                self.trackFinished()
            }
        }
        if !engine.isRunning {
            do { try engine.start() } catch {
                message = "Could not start the audio engine. \(error.localizedDescription)"
                return
            }
        }
        startOffset = Double(startFrame) / rate
        position = startOffset
        player.play()
        isPlaying = true
        lastTick = Date()
        updateNowPlaying()
    }

    private func currentTime() -> Double {
        guard isPlaying, let nodeTime = player.lastRenderTime, let pt = player.playerTime(forNodeTime: nodeTime), pt.sampleRate > 0 else {
            return position
        }
        let t = startOffset + Double(pt.sampleTime) / pt.sampleRate
        return min(max(t, startOffset), duration)
    }

    private func trackFinished() {
        if let i = currentIndex, i + 1 < queue.count {
            play(index: i + 1)
        } else {
            finishQueue()
        }
    }

    private func finishQueue() {
        generation += 1
        player.stop()
        isPlaying = false
        position = 0
        updateNowPlaying()
        Speak.announce("Finished playing.")
    }

    private func stopPlayback() {
        generation += 1
        player.stop()
        isPlaying = false
    }

    private func tick() {
        let now = Date()
        let elapsed = now.timeIntervalSince(lastTick)
        lastTick = now
        if isPlaying {
            position = currentTime()
            onPlayingTick?(elapsed)
        }
        if let deadline = sleepDeadline {
            let left = deadline.timeIntervalSince(now)
            if left <= 0 {
                sleepDeadline = nil
                sleepRemaining = nil
                pause()
                engine.mainMixerNode.outputVolume = 1
                Haptics.success()
                Speak.announce("Sleep timer finished. Paused.")
            } else {
                sleepRemaining = left
                engine.mainMixerNode.outputVolume = left < 10 ? Float(left / 10) : 1
            }
        }
    }

    private func updateNowPlaying() {
        guard let t = currentTrack else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: t.title,
            MPMediaItemPropertyArtist: t.artist,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: position,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
    }

    private func setUpRemoteCommands() {
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.resume() }; return .success }
        c.pauseCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.pause() }; return .success }
        c.togglePlayPauseCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.togglePlayPause() }; return .success }
        c.nextTrackCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.next() }; return .success }
        c.previousTrackCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.previous() }; return .success }
        c.skipForwardCommand.preferredIntervals = [15]
        c.skipBackwardCommand.preferredIntervals = [15]
        c.skipForwardCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.skip(by: 15) }; return .success }
        c.skipBackwardCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.skip(by: -15) }; return .success }
        c.changePlaybackPositionCommand.addTarget { [weak self] event in
            if let e = event as? MPChangePlaybackPositionCommandEvent {
                let t = e.positionTime
                DispatchQueue.main.async { self?.seek(to: t) }
            }
            return .success
        }
    }

    private func observeSystem() {
        let nc = NotificationCenter.default
        nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            guard let self = self,
                  let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            if type == .began {
                self.pause()
            } else if let optRaw = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt,
                      AVAudioSession.InterruptionOptions(rawValue: optRaw).contains(.shouldResume) {
                self.resume()
            }
        }
        nc.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            guard let self = self,
                  let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  let reason = AVAudioSession.RouteChangeReason(rawValue: raw) else { return }
            if reason == .oldDeviceUnavailable, self.isPlaying {
                self.pause()
                Speak.announce("Speaker disconnected. Paused.")
            }
        }
        nc.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            guard let self = self, let f = self.file else { return }
            let wasPlaying = self.isPlaying
            let pos = self.position
            self.isPlaying = false
            self.configureGraph(format: f.processingFormat)
            if wasPlaying { self.startPlayback(from: pos) }
        }
    }
}
