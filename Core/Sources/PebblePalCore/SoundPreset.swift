// SPDX-License-Identifier: GPL-2.0-or-later
// Pebble Pal, a VoiceOver-first companion for small Bluetooth speakers.

import Foundation

/// Equaliser presets. Ten bands, gains in decibels. Original values chosen by ear-friendly rules of thumb.
public enum SoundPreset: String, CaseIterable, Identifiable, Codable {
    case flat, bassBoost, voiceClarity, nightMode, trebleLift

    public var id: String { rawValue }

    /// Centre frequencies of the ten equaliser bands, in hertz.
    public static let frequencies: [Float] = [60, 120, 250, 500, 1000, 2000, 4000, 6000, 10000, 16000]

    public static let minGain: Float = -12
    public static let maxGain: Float = 12

    public var title: String {
        switch self {
        case .flat: return "Flat"
        case .bassBoost: return "Bass boost"
        case .voiceClarity: return "Voice clarity"
        case .nightMode: return "Night mode"
        case .trebleLift: return "Bright"
        }
    }

    public var summary: String {
        switch self {
        case .flat: return "No changes. The sound as it was recorded."
        case .bassBoost: return "More low end and thump, for music on a small speaker."
        case .voiceClarity: return "Less rumble and more presence, so speech and podcasts are easier to follow."
        case .nightMode: return "Softer bass and treble so it carries less through walls. It does not make loud parts quieter."
        case .trebleLift: return "More sparkle and detail at the top end."
        }
    }

    public var gains: [Float] {
        switch self {
        case .flat: return [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        case .bassBoost: return [6, 5, 3, 1, 0, 0, 0, 0, 0, 0]
        case .voiceClarity: return [-4, -3, -2, 0, 2, 4, 4, 2, 0, -2]
        case .nightMode: return [-6, -4, -1, 0, 0, 0, -1, -2, -3, -4]
        case .trebleLift: return [-2, -1, 0, 0, 0, 1, 3, 4, 4, 3]
        }
    }

    /// Pre-gain that stops boosted settings from clipping: half of the biggest boost, as a cut.
    public static func preamp(for gains: [Float]) -> Float {
        let top = max(0, gains.max() ?? 0)
        return -top * 0.5
    }

    public var preamp: Float { SoundPreset.preamp(for: gains) }

    /// Returns the preset whose gains match exactly, if any.
    public static func matching(_ gains: [Float]) -> SoundPreset? {
        allCases.first { $0.gains == gains }
    }

    public static func clamp(_ gain: Float) -> Float {
        min(maxGain, max(minGain, gain))
    }

    /// Spoken name of a band, such as "60 hertz" or "1 kilohertz".
    public static func bandName(_ index: Int) -> String {
        guard frequencies.indices.contains(index) else { return "Band" }
        let f = frequencies[index]
        if f >= 1000 {
            let k = f / 1000
            let text = k == k.rounded() ? String(Int(k)) : String(k)
            return "\(text) kilohertz"
        }
        return "\(Int(f)) hertz"
    }

    /// Spoken gain, such as "plus 3 decibels", "minus 1 decibel" or "0 decibels".
    public static func spokenGain(_ gain: Float) -> String {
        let value = Int(gain.rounded())
        if value == 0 { return "0 decibels" }
        let unit = abs(value) == 1 ? "decibel" : "decibels"
        return value > 0 ? "plus \(value) \(unit)" : "minus \(abs(value)) \(unit)"
    }
}
