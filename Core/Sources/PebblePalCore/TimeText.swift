// SPDX-License-Identifier: GPL-2.0-or-later
// Pebble Pal, a VoiceOver-first companion for small Bluetooth speakers.

import Foundation

public enum TimeText {
    /// "3:05" or "1:02:03".
    public static func clock(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.isFinite ? seconds : 0))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%d:%02d", m, s)
    }

    /// "1 hour 5 minutes", "3 minutes 5 seconds", "20 seconds".
    public static func spoken(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.isFinite ? seconds : 0))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        var parts: [String] = []
        if h > 0 { parts.append("\(h) \(h == 1 ? "hour" : "hours")") }
        if m > 0 { parts.append("\(m) \(m == 1 ? "minute" : "minutes")") }
        if h == 0 && (s > 0 || parts.isEmpty) { parts.append("\(s) \(s == 1 ? "second" : "seconds")") }
        return parts.joined(separator: " ")
    }
}

public enum SleepTimerOption: Int, CaseIterable, Identifiable {
    case off = 0, fifteen = 15, thirty = 30, fortyFive = 45, sixty = 60, ninety = 90

    public var id: Int { rawValue }
    public var minutes: Int { rawValue }
    public var title: String {
        self == .off ? "Off" : "\(rawValue) minutes"
    }
}
