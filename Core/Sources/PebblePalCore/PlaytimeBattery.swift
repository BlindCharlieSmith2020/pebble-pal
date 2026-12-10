// SPDX-License-Identifier: GPL-2.0-or-later
// Pebble Pal, a VoiceOver-first companion for small Bluetooth speakers.

import Foundation

/// An honest estimate of speaker battery, worked out from how long this app has played audio
/// to a Bluetooth speaker since you marked it fully charged. iOS does not let apps read the
/// battery level of a plain Bluetooth speaker, so this is only a guide.
public struct PlaytimeBattery: Codable, Equatable {
    public var ratedHours: Double
    public var playedSeconds: Double
    public var markedFullAt: Date?

    public init(ratedHours: Double = 6, playedSeconds: Double = 0, markedFullAt: Date? = nil) {
        self.ratedHours = ratedHours
        self.playedSeconds = playedSeconds
        self.markedFullAt = markedFullAt
    }

    public var isTracking: Bool { markedFullAt != nil }

    public mutating func markFull(now: Date = Date()) {
        playedSeconds = 0
        markedFullAt = now
    }

    public mutating func stopTracking() {
        playedSeconds = 0
        markedFullAt = nil
    }

    public mutating func addPlayed(seconds: Double) {
        guard isTracking, seconds > 0 else { return }
        playedSeconds += seconds
    }

    public var fractionRemaining: Double {
        guard ratedHours > 0 else { return 0 }
        return min(1, max(0, 1 - playedSeconds / (ratedHours * 3600)))
    }

    public var percentRemaining: Int { Int((fractionRemaining * 100).rounded()) }

    public var secondsRemaining: Double { fractionRemaining * ratedHours * 3600 }

    public var spokenSummary: String {
        guard isTracking else {
            return "Not tracking yet. Charge the speaker fully, then choose Mark speaker as fully charged."
        }
        if fractionRemaining <= 0 {
            return "Estimated empty. Time to charge it. This is a guess from play time, not a reading from the speaker."
        }
        let low = fractionRemaining <= 0.2 ? " It is probably time to charge soon." : ""
        return "About \(TimeText.spoken(roundedRemaining)) left, roughly \(percentRemaining) percent.\(low) This is a guess from play time, not a reading from the speaker."
    }

    private var roundedRemaining: Double {
        // Round to the nearest 5 minutes so the guess does not sound falsely exact.
        let step = 300.0
        return max(step, (secondsRemaining / step).rounded() * step)
    }
}
