# JustHale

A calm, universal SwiftUI breathing app for **iPhone and iPad** (iOS 17+).

## Features

- **Guided Breathing (`Breathe`)** — Animated layered breathing orb synced to phase timing, with pause/resume/stop, cycle count, optional haptics, and completion summary.
- **Manual Breath Tracker (`Track`)** — Track real inhale and exhale durations using either **Tap to Toggle** or **Hold to Inhale**, showing live average inhale/exhale times, In:Ex ratio, and session saving.
- **Exercise Library (`Exercises`)** — Includes *Box Breathing* (4-4-4-4), *4-7-8 Relax* (4-7-8-0), *Coherent Breath* (5-0-5-0), *Long Exhale* (3-1-6-0), and *Energizing Breath* (4-0-2-0), plus custom pattern creation.
- **History & Stats (`History`)** — 7-day mindful minutes bar chart (`Swift Charts`), daily streak, total breaths, average inhale/exhale durations, and swipe-to-delete session history persisted locally via `UserDefaults`.
- **Adaptive Universal UI** — `TabView` on iPhone (compact width) and `NavigationSplitView` sidebar with wider two-column layouts on iPad (regular width).

## Requirements

- Xcode 27.3+ (or Xcode 16+) with iOS Simulator runtime
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (optional, to regenerate `JustHale.xcodeproj` from `project.yml`)

## Installed Tooling

- Homebrew: `xcodegen`, `xcbeautify`, `xcode-build-server`, `swiftlint`
- Antigravity IDE extensions: `swiftlang.swift-vscode`, `sweetpad.sweetpad`, `llvm-vs-code-extensions.lldb-dap`

## Common Commands

```bash
# Regenerate Xcode project after editing project.yml
xcodegen generate

# Build and run unit tests on an iPhone simulator
xcodebuild -project JustHale.xcodeproj -scheme JustHale \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test | xcbeautify

# Open in Xcode
open JustHale.xcodeproj
```
