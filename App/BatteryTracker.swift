// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation
import PebblePalCore

final class BatteryTracker: ObservableObject {
    @Published private(set) var estimate: PlaytimeBattery
    private static let key = "playtimeBattery"
    private var unsaved = 0.0

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode(PlaytimeBattery.self, from: data) {
            estimate = saved
        } else {
            estimate = PlaytimeBattery(ratedHours: 6)
        }
    }

    func add(seconds: Double) {
        guard estimate.isTracking else { return }
        estimate.addPlayed(seconds: seconds)
        unsaved += seconds
        if unsaved >= 30 { save() }
    }

    func markFull() {
        estimate.markFull()
        save()
    }

    func stopTracking() {
        estimate.stopTracking()
        save()
    }

    func setRatedHours(_ hours: Double) {
        estimate.ratedHours = hours
        save()
    }

    private func save() {
        unsaved = 0
        if let data = try? JSONEncoder().encode(estimate) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
