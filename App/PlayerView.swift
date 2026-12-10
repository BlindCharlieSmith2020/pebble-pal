// SPDX-License-Identifier: GPL-2.0-or-later

import SwiftUI
import UniformTypeIdentifiers
import PebblePalCore

struct PlayerView: View {
    @EnvironmentObject var player: PlayerEngine
    @EnvironmentObject var library: LibraryStore
    @State private var showFiles = false
    @State private var showMusic = false
    @State private var sleepChoice: SleepTimerOption = .off

    var body: some View {
        NavigationStack {
            List {
                nowPlaying
                    .listRowSeparator(.hidden)
                transport
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                Section("Sleep timer") {
                    Picker("Stop after", selection: $sleepChoice) {
                        ForEach(SleepTimerOption.allCases) { Text($0.title).tag($0) }
                    }
                    .onChange(of: sleepChoice) { _, newValue in
                        Haptics.select()
                        player.setSleepTimer(minutes: newValue.minutes)
                    }
                    if let left = player.sleepRemaining {
                        Text("Stops in \(TimeText.spoken(left))")
                            .accessibilityLabel("Sleep timer stops in \(TimeText.spoken(left))")
                    }
                }
                Section("Add music") {
                    Button { Haptics.tap(); showFiles = true } label: {
                        Label("Add audio files", systemImage: "folder.badge.plus")
                    }
                    .accessibilityHint("Pick songs, podcasts or audiobooks from the Files app.")
                    Button { Haptics.tap(); showMusic = true } label: {
                        Label("Add from Music and Podcasts", systemImage: "music.note.list")
                    }
                    .accessibilityHint("Pick downloaded songs and podcast episodes from your device.")
                }
                if !player.queue.isEmpty {
                    Section("Now in the queue") {
                        ForEach(Array(player.queue.enumerated()), id: \.element.id) { index, track in
                            Button {
                                Haptics.tap()
                                player.play(index: index)
                            } label: {
                                TrackRow(track: track, isCurrent: player.currentIndex == index)
                            }
                            .accessibilityAddTraits(player.currentIndex == index ? .isSelected : [])
                        }
                        Button(role: .destructive) {
                            Haptics.warning()
                            player.clearQueue()
                        } label: {
                            Label("Clear queue", systemImage: "trash")
                        }
                    }
                }
                Section("Your imported files") {
                    if library.tracks.isEmpty {
                        Text("Nothing here yet. Use Add audio files.")
                    }
                    ForEach(Array(library.tracks.enumerated()), id: \.element.id) { index, track in
                        Button {
                            Haptics.tap()
                            player.setQueue(library.tracks, startAt: index)
                        } label: {
                            TrackRow(track: track, isCurrent: false)
                        }
                        .accessibilityHint("Plays this one, then the rest of your imported files.")
                    }
                    .onDelete { offsets in
                        for i in offsets { library.delete(library.tracks[i]) }
                    }
                }
                if !player.message.isEmpty {
                    Section { Text(player.message) }
                }
            }
            .navigationTitle("Player")
            .fileImporter(isPresented: $showFiles, allowedContentTypes: [.audio], allowsMultipleSelection: true) { result in
                if case .success(let urls) = result { library.importFiles(urls) }
            }
            .sheet(isPresented: $showMusic) {
                MusicPicker(onPick: { collection in
                    showMusic = false
                    let result = LibraryStore.tracks(from: collection)
                    if !result.tracks.isEmpty { player.append(result.tracks) }
                    if result.skipped > 0 {
                        let text = "\(result.skipped) could not be added, because they are protected or not downloaded to this device."
                        player.message = text
                        Speak.announce(text)
                    }
                }, onCancel: { showMusic = false })
            }
        }
    }

    private var nowPlaying: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let t = player.currentTrack {
                Text(t.title).font(.title2.bold())
                if !t.artist.isEmpty { Text(t.artist).font(.title3) }
                ProgressView(value: min(player.position, max(player.duration, 1)), total: max(player.duration, 1))
                    .accessibilityHidden(true)
                Text("\(TimeText.clock(player.position)) of \(TimeText.clock(player.duration))")
                    .font(.body.monospacedDigit())
                    .accessibilityHidden(true)
            } else {
                Text("Nothing playing").font(.title2.bold())
                Text("Add some audio below, then double-tap it to play.")
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(player.currentTrack.map { "\($0.title)\($0.artist.isEmpty ? "" : ", " + $0.artist)" } ?? "Nothing playing")
        .accessibilityValue(player.currentTrack == nil ? "" : "\(player.isPlaying ? "Playing" : "Paused"), \(TimeText.spoken(player.position)) of \(TimeText.spoken(player.duration))")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: Haptics.light(); player.skip(by: 15)
            case .decrement: Haptics.light(); player.skip(by: -15)
            @unknown default: break
            }
        }
        .accessibilityHint("Swipe up or down to skip 15 seconds.")
    }

    private var transport: some View {
        VStack(spacing: 12) {
            Button {
                Haptics.tap()
                player.togglePlayPause()
            } label: {
                Label(player.isPlaying ? "Pause" : "Play", systemImage: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title.weight(.bold))
                    .frame(minHeight: 48)
            }
            .buttonStyle(BigButtonStyle())
            .accessibilityLabel(player.isPlaying ? "Pause" : "Play")
            HStack(spacing: 12) {
                small("Previous", "backward.end.fill") { player.previous() }
                small("Back 15 seconds", "gobackward.15") { player.skip(by: -15) }
                small("Forward 15 seconds", "goforward.15") { player.skip(by: 15) }
                small("Next", "forward.end.fill") { player.next() }
            }
        }
        .padding(.vertical, 4)
    }

    private func small(_ label: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: icon)
        }
        .buttonStyle(BigButtonStyle(prominent: false))
        .accessibilityLabel(label)
    }
}

struct TrackRow: View {
    let track: Track
    let isCurrent: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(track.title).font(.headline)
            if !track.artist.isEmpty { Text(track.artist).font(.subheadline) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(track.title)\(track.artist.isEmpty ? "" : ", " + track.artist)\(isCurrent ? ", now playing" : "")")
    }
}
