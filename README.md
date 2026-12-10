# Pebble Pal

A VoiceOver-first companion for a small portable Bluetooth speaker such as the Creative Stage Air V2 (Creative's portable soundbar). Free software, GPL-2.0-or-later. Not made or endorsed by Creative Technology.

## What it does (public iOS APIs only)
- Shows which output iOS is using (AVAudioSession route) and lets you choose a speaker (AVRoutePickerView).
- Volume up and down with big buttons plus the system slider (MPVolumeView).
- Plays local files and downloaded Music/podcast items through AVAudioEngine with a ten-band equaliser and presets: Flat, Bass boost, Voice clarity, Night mode, Bright.
- Responds to the speaker's own play, pause, next and previous buttons (MPRemoteCommandCenter, AVRCP).
- Sleep timer with fade-out, left/right speaker check beeps, haptics.
- Battery: iOS does not expose a plain Bluetooth speaker's battery to apps, so the app keeps an honest play-time estimate after you mark the speaker fully charged.

## What it can't do
Read the speaker's real battery, change its LEDs or modes, update firmware, or equalise other apps' audio. Protected Apple Music songs can't be played through the equaliser.

## Build
Xcode 16, XcodeGen: `xcodegen generate`, then build the PebblePal scheme. `Core` is a Swift package with unit tests (`swift test --package-path Core`). CI produces an unsigned IPA for sideloading.
