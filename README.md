<h1 align="center">
  <img src="Jiminy/Assets.xcassets/AppIcon.appiconset/Mac128.png" width="44" height="44" align="absmiddle" alt="">
  Jiminy
</h1>

<p align="center"><strong>One month on a page. One day on each line.</strong><br>
Keep a memory, mark your habits, and see how your days and nights compare.</p>

<p align="center">
  <a href="https://github.com/jjanisheck/jiminy-habits/raw/refs/heads/main/Web/Jiminy.html"><strong>Download Jiminy.html</strong></a> &nbsp; · &nbsp;
  <a href="https://raw.githubusercontent.com/jjanisheck/jiminy-habits/main/Tutorial/Jiminy-Widescreen.mp4"><strong>Widescreen video</strong></a> &nbsp; · &nbsp;
  <a href="https://raw.githubusercontent.com/jjanisheck/jiminy-habits/main/Tutorial/Jiminy-Portrait.mp4"><strong>Phone video</strong></a>
</p>

[![Play A month in Jiminy, a 96-second walkthrough of the journal with sample entries](Tutorial/Preview.jpg)](https://raw.githubusercontent.com/jjanisheck/jiminy-habits/main/Tutorial/Jiminy-Widescreen.mp4)

<p align="center">
  <strong>A month in Jiminy</strong> &nbsp; · &nbsp; 1 min 36 sec &nbsp; · &nbsp; 11 chapters &nbsp; · &nbsp;
  <a href="Tutorial/Jiminy-Monthly-Guide.en.srt">English captions</a>
</p>

## Start with the HTML version

Jiminy runs in a browser on phones, tablets and desktops. It fits the page to portrait or landscape and leaves room for the iPhone Duo’s side controls. You don’t need an account or a server.

1. **Save the app.** Open [Jiminy.html on GitHub](Web/Jiminy.html) and choose **Download raw file**. Save it as `Jiminy.html` on your Desktop, then double-click it to open the journal offline. If your browser adds `.txt`, remove that extension.
2. **Using a copy on a website?** Bookmark the page and come back in the same browser profile. To get an offline copy, choose **drive icon → Save a blank HTML copy**.
3. **Make room for the month.** Choose **drive icon → Full screen** where available. On Mac, the [optional launcher](Web/README.md#mac-launcher) opens a dedicated window without tabs or an address bar.
4. **Choose a typeface.** Open the drive icon beside **+** and look for **Journal typeface**. Compare the same month in [Atkinson](Previews/Web-Atkinson.png) and [Lora](Previews/Web-Lora.png), or pick **Handwriting** for the original look.
5. **Get help anytime.** Choose **drive icon → How to use Jiminy**. The guide works offline too.

> **The HTML file contains the app. The JSON backup contains your entries.** The website, the offline file and the Apple app keep separate journals. To move between browser copies, choose **drive icon → Export journal backup** in the original, then **Restore journal backup** in the destination. Restoring replaces every month. Back up before clearing browser data, moving the file or switching devices. Keep your JSON file private.

[Browser instructions and troubleshooting](Web/README.md) · [Sharing the HTML file on Janisheck.com](Web/README.md#sharing-jiminy-on-janisheckcom)

## Use the Apple app with iCloud

On iPhone, iPhone Duo, iPad and Mac, the Apple app saves locally and syncs through your private iCloud database. Sign in to the same Apple Account on each device and select the **cloud icon** to check sync status. Use the same build type across devices. Development and TestFlight have separate journals.

Open the **cloud icon → Journal typeface** to choose a reading style. On Mac, you can also press **⌘,** (Command and comma).

- **Atkinson** pairs clear habit names, dates and memories with a Lora month heading. This is the default.
- **Lora** uses a book-style serif throughout the page.
- **Handwriting** matches the original look in the tutorial.

Each device remembers its own choice. Changing the typeface updates every month, including locked pages, and leaves your entries untouched.

## Make your first entry

1. **Add a habit.** Select **+** at the top right. Try **Walk**, choose a color and an icon, then select **Add habit**. The grid shows eight habits at a time. Use the little arrow above the dates to see the next group.
2. **Find today’s row.** Look for the highlight. Tap a square to open the day’s checklist, mark **Walk**, then choose **Done**. With a mouse, click the square once to fill it and again to clear it.
3. **Save a memory.** Select the line to the left of the squares. Write something you’ll want to remember, like *First snow on the lake trail*, then choose **Save**.
4. **Rate the day and your sleep.** Select either graph on the same row. Give each a score from **5** on the left to **1** on the right. Five is best. Select a score again to clear it.

Select any day number through today to highlight the full row. Read across from the memory to the colored squares, the date, **Day Rating** and **Sleep Score**. A gap in a graph means you left that score blank.

[![December on Mac with eight habit columns and separate graphs for day rating and sleep score](Previews/Mac.png)](Previews/Mac.png)

<p align="center">
  <a href="Previews/iPhone.png">iPhone</a> &nbsp; · &nbsp;
  <a href="Previews/iPhoneDuo.png">iPhone Duo</a> &nbsp; · &nbsp;
  <a href="Previews/Months.png">All twelve seasonal illustrations</a>
</p>

## Catch up before the month ends

**Missed yesterday?** Select yesterday’s row or use the arrows inside the checklist or score editor. You can update any day through today in the current month.

**Changing a habit?** Select its name above the grid. Edits apply to the whole current month and carry forward. Removing a habit also removes its marks for this month. Earlier months keep their original entries.

**Turning the page.** At local midnight on the first, the previous month locks. Active habits carry over automatically. Squares, memories and scores start fresh. Use the arrows next to **+** to look back and return.

<details>
<summary><strong>Find a step in the video</strong></summary>

Both [widescreen](Tutorial/Jiminy-Widescreen.mp4) and [portrait](Tutorial/Jiminy-Portrait.mp4) have the same chapters. If the MP4 downloads, open it in your video player.

| Time | Chapter | Time | Chapter |
| --- | --- | --- | --- |
| 0:00 | Read a row | 0:58 | Catch up on yesterday |
| 0:05 | Add a habit | 1:08 | Edit a habit |
| 0:18 | Check in on iPhone | 1:17 | Review the month |
| 0:32 | Mark a square on Mac | 1:22 | Start a fresh page |
| 0:36 | Write a memory | 1:27 | Revisit a locked month |
| 0:45 | Rate your day and sleep | | |

</details>

## Project guides

- [Browser edition](Web/README.md) covers local storage, backups, the Mac launcher and browser tests.
- [Journal history and iCloud](Docs/Sync.md) explains how edits sync and which month they affect.
- [Artwork and startup screens](Docs/Artwork.md) shows the icons, parchment and monthly scenes.
- [TestFlight](Docs/TestFlight.md) covers signing, production iCloud and uploads.

<details>
<summary><strong>Build and test the Apple app</strong></summary>

Jiminy uses SwiftUI, SwiftData and CloudKit. The Xcode project targets iOS and iPadOS 17 or later and macOS 14 or later, with no third-party packages. Both apps include the [journal fonts and their licenses](Docs/Artwork.md#journal-fonts).

For an independent build with iCloud, use your own Apple Developer team, bundle ID and CloudKit container in the project settings, entitlements and `Store.cloudID`. The local test configuration below works without iCloud.

1. Open [Jiminy.xcodeproj](Jiminy.xcodeproj) in Xcode.
2. Choose **Jiminy** for Mac or **Jiminy-iOS** for an iPhone or iPad simulator.
3. For a demo with in-memory sample entries, add `-previewJournal` to the Debug scheme’s launch arguments. Run with **⌘R**. For live sync, remove the argument and use a signed build with access to the app’s iCloud container.

Run the Mac data tests from the repository root without signing or contacting iCloud.

```sh
xcodebuild test -project Jiminy.xcodeproj -scheme Jiminy \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO SWIFT_ACTIVE_COMPILATION_CONDITIONS='DEBUG LOCAL_ONLY'
```

For the phone workflow and launch screen tests, select an iPhone simulator in **Jiminy-iOS** and press **⌘U**.

For project settings, edit [project.yml](project.yml) and run `xcodegen generate`. Commit the updated Xcode project alongside the configuration.

</details>
