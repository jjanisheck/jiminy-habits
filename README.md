# Jiminy

Jiminy is a monthly habit journal for iPhone, iPad, and Mac. Each row pairs a daily memory with your habits, a day rating, and a sleep score. A different seasonal illustration heads each month.

![December in Jiminy with sample habits, memories, and daily scores](Previews/Mac.png)

[iPhone](Previews/iPhone.png) · [iPhone Duo](Previews/iPhoneDuo.png) · [All twelve months](Previews/Months.png)

## Your first month

1. Choose **+** and give a habit a one-word name. Pick a color and icon. Select a column heading to edit or remove a habit.
2. Check off a habit by clicking its square on Mac. On iPhone or iPad, tap a square to open the day's checklist. The grid shows eight habits at a time.
3. Select the line to the left of the squares, write something you want to remember, and choose **Save**.
4. Select either graph to rate the day or your sleep from **1** to **5**, with **5** being best. Select a rating again to clear it. Both ratings are manual.

Select a day number to highlight its row across both graphs. The month arrows let you revisit earlier pages. At local midnight on the first of each month, the previous page becomes read-only. Active habits carry forward with empty squares.

## Sync across devices

Sign in to the same Apple Account on each device. Jiminy saves changes locally, then syncs them through your private iCloud database. The cloud button shows sync status. For a shared journal, use the same build type on every device. Development and TestFlight use separate iCloud environments.

## Build and test

Jiminy runs on iOS and iPadOS 17 or later and macOS 14 or later. It uses SwiftUI, SwiftData, and CloudKit. The Xcode project is included and has no third-party packages.

1. Open [Jiminy.xcodeproj](Jiminy.xcodeproj) in Xcode.
2. Choose **Jiminy** for Mac or **Jiminy-iOS** for an iPhone or iPad simulator.
3. For a demo with in-memory sample entries, add `-previewJournal` to the Debug scheme's launch arguments. Run the app with **⌘R**. For live sync, remove the argument and use a signed build with access to the app's iCloud container.

Run the Mac data tests without signing or contacting iCloud from the repository root.

```sh
xcodebuild test -project Jiminy.xcodeproj -scheme Jiminy \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO SWIFT_ACTIVE_COMPILATION_CONDITIONS='DEBUG LOCAL_ONLY'
```

For the phone workflow and launch screen tests, select an iPhone simulator in **Jiminy-iOS** and press **⌘U**.

## Project guides

- [Journal history and iCloud sync](Docs/Sync.md) explains month boundaries and how offline edits merge.
- [TestFlight releases](Docs/TestFlight.md) covers signing, production iCloud, and uploads for both platforms.
- [Artwork and startup screens](Docs/Artwork.md) includes the icon files and previews for different screen sizes.

For project settings, edit [project.yml](project.yml) and run `xcodegen generate`. Commit the updated Xcode project alongside the configuration.
