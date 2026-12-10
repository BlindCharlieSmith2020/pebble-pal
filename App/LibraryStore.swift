// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation
import AVFoundation
import MediaPlayer
import UniformTypeIdentifiers

/// Audio files you have imported. They are copied into the app's Documents/Imported folder,
/// which also shows up in the Files app under Pebble Pal.
final class LibraryStore: ObservableObject {
    @Published private(set) var tracks: [Track] = []
    @Published var message: String = ""

    private let folder: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        folder = docs.appendingPathComponent("Imported", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        refresh()
    }

    static let audioExtensions: Set<String> = ["mp3", "m4a", "aac", "wav", "aif", "aiff", "caf", "flac", "m4b", "mp4", "alac"]

    func refresh() {
        let urls = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        let audio = urls.filter { Self.audioExtensions.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        tracks = audio.map { Track(title: $0.deletingPathExtension().lastPathComponent, artist: "", url: $0) }
        let snapshot = tracks
        Task {
            for t in snapshot {
                let (title, artist) = await Self.metadata(for: t.url)
                await MainActor.run {
                    if let i = self.tracks.firstIndex(where: { $0.url == t.url }) {
                        if let title = title, !title.isEmpty { self.tracks[i].title = title }
                        if let artist = artist { self.tracks[i].artist = artist }
                    }
                }
            }
        }
    }

    func importFiles(_ urls: [URL]) {
        var added = 0
        var failed = 0
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            var dest = folder.appendingPathComponent(url.lastPathComponent)
            var n = 1
            while FileManager.default.fileExists(atPath: dest.path) {
                let base = url.deletingPathExtension().lastPathComponent
                dest = folder.appendingPathComponent("\(base) \(n).\(url.pathExtension)")
                n += 1
            }
            do {
                try FileManager.default.copyItem(at: url, to: dest)
                added += 1
            } catch {
                failed += 1
            }
        }
        refresh()
        message = failed == 0 ? "Added \(added) \(added == 1 ? "file" : "files")." : "Added \(added), could not add \(failed)."
        Speak.announce(message)
    }

    func delete(_ track: Track) {
        try? FileManager.default.removeItem(at: track.url)
        refresh()
    }

    /// Turns songs and podcast episodes chosen in the Music picker into playable tracks.
    /// Songs that are protected or not downloaded to this device have no file and are skipped.
    static func tracks(from collection: MPMediaItemCollection) -> (tracks: [Track], skipped: Int) {
        var out: [Track] = []
        var skipped = 0
        for item in collection.items {
            guard let url = item.assetURL, !item.isCloudItem else { skipped += 1; continue }
            out.append(Track(title: item.title ?? "Untitled", artist: item.artist ?? item.podcastTitle ?? "", url: url))
        }
        return (out, skipped)
    }

    private static func metadata(for url: URL) async -> (String?, String?) {
        let asset = AVURLAsset(url: url)
        guard let items = try? await asset.load(.commonMetadata) else { return (nil, nil) }
        func text(_ id: AVMetadataIdentifier) async -> String? {
            guard let item = AVMetadataItem.metadataItems(from: items, filteredByIdentifier: id).first else { return nil }
            return try? await item.load(.stringValue)
        }
        let title = await text(.commonIdentifierTitle)
        let artist = await text(.commonIdentifierArtist)
        return (title, artist)
    }
}
