// SPDX-License-Identifier: GPL-2.0-or-later
// Pebble Pal, a VoiceOver-first companion for small Bluetooth speakers.

import XCTest
@testable import PebblePalCore

final class CoreTests: XCTestCase {
    func testPresetsHaveTenBands() {
        for p in SoundPreset.allCases {
            XCTAssertEqual(p.gains.count, SoundPreset.frequencies.count, p.title)
            for g in p.gains { XCTAssertTrue(g >= SoundPreset.minGain && g <= SoundPreset.maxGain) }
        }
    }

    func testPreampCutsBoostedPresets() {
        XCTAssertEqual(SoundPreset.flat.preamp, 0)
        XCTAssertEqual(SoundPreset.bassBoost.preamp, -3)
        XCTAssertEqual(SoundPreset.nightMode.preamp, 0)
    }

    func testMatchingAndClamp() {
        XCTAssertEqual(SoundPreset.matching(SoundPreset.voiceClarity.gains), .voiceClarity)
        XCTAssertNil(SoundPreset.matching([1, 0, 0, 0, 0, 0, 0, 0, 0, 0]))
        XCTAssertEqual(SoundPreset.clamp(40), 12)
        XCTAssertEqual(SoundPreset.clamp(-40), -12)
    }

    func testSpokenBandsAndGains() {
        XCTAssertEqual(SoundPreset.bandName(0), "60 hertz")
        XCTAssertEqual(SoundPreset.bandName(4), "1 kilohertz")
        XCTAssertEqual(SoundPreset.bandName(8), "10 kilohertz")
        XCTAssertEqual(SoundPreset.spokenGain(3), "plus 3 decibels")
        XCTAssertEqual(SoundPreset.spokenGain(-1), "minus 1 decibel")
        XCTAssertEqual(SoundPreset.spokenGain(0), "0 decibels")
    }

    func testTimeText() {
        XCTAssertEqual(TimeText.clock(65), "1:05")
        XCTAssertEqual(TimeText.clock(3723), "1:02:03")
        XCTAssertEqual(TimeText.spoken(3600), "1 hour")
        XCTAssertEqual(TimeText.spoken(3900), "1 hour 5 minutes")
        XCTAssertEqual(TimeText.spoken(185), "3 minutes 5 seconds")
        XCTAssertEqual(TimeText.spoken(0), "0 seconds")
    }

    func testBatteryEstimate() {
        var b = PlaytimeBattery(ratedHours: 6)
        XCTAssertFalse(b.isTracking)
        b.addPlayed(seconds: 1000)
        XCTAssertEqual(b.playedSeconds, 0)
        b.markFull()
        XCTAssertEqual(b.percentRemaining, 100)
        b.addPlayed(seconds: 3 * 3600)
        XCTAssertEqual(b.percentRemaining, 50)
        XCTAssertTrue(b.spokenSummary.contains("3 hours"))
        b.addPlayed(seconds: 10 * 3600)
        XCTAssertEqual(b.percentRemaining, 0)
        XCTAssertTrue(b.spokenSummary.contains("empty"))
        b.stopTracking()
        XCTAssertFalse(b.isTracking)
    }
}
