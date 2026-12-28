# Jiminy in a browser

Open [Jiminy.html](Jiminy.html) in your browser. Use the download or raw file option when viewing the project on GitHub. The page includes its own artwork, styles, scripts, icons and fonts. Opening it requires no build, server or internet connection.

## Using the journal

- Use **+** to add a one-word habit. Select a heading to edit it. After eight habits, use the small arrow above the date column to change groups.
- Click a square with a mouse to mark it. On touchscreens, tap a square to open a larger checklist for the day. The arrows inside the checklist change the date.
- Write a memory on the line to the left. Select either graph to set both scores. Select a score again to clear it.
- Tap the date number to highlight a row. Use the month arrows at the top to view earlier months. Your previous page locks at local midnight on the first. Active habits carry over with fresh squares.
- The page adapts to the available browser area and device safe areas. Phone landscape has short rows. Use the day arrows in the checklist and score editor for precise selection.

## Keeping your journal

Use the same file path, browser and profile each time. Your entries stay in that browser's local storage. They never sync to the native app or iCloud. Normal cookies are too small for a growing journal. See MDN's [cookie storage guidance](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Cookies#data_storage) and [local file storage caveats](https://developer.mozilla.org/en-US/docs/Web/API/Window/localStorage#description).

Choose the **drive icon** in the top right for these options.

- **Export journal backup** saves every month to a plain-text JSON file. Keep backups private. Export regularly and before moving or renaming the HTML, changing browsers or clearing site data.
- **Restore journal backup** checks the file and asks for confirmation before replacing the local journal, including locked months.
- **Full screen** hides browser controls where supported. Use the same menu or Escape to return.
- **Save a blank HTML copy** downloads the app without entries. Opening it in the same storage area can still display the existing journal.

Private browsing sessions may lose data on close. If saving is blocked, Jiminy displays a warning and lets you export your session. A storage error while saving leaves the previous journal intact.

## Mac launcher

Keep **Jiminy Web.app** beside **Jiminy.html**. The launcher opens the page in Chrome's app mode. It can also use Brave or Edge if Chrome is absent. Opening that same file in the same browser profile uses the same journal. Double-clicking the HTML directly opens a normal browser window.

To build the local Mac launcher from this folder, run `bash desktop.sh`. It creates the pair in `../DerivedData/Web/Desktop/` with a locally signed launcher for this Mac. Copy both to a folder of your choice. The launcher uses the existing app icon and requires the Swift compiler and macOS command line tools to build.

## Rebuilding and testing

The checked-in HTML is the complete browser edition. Edit `template.html`, `journal.css`, `model.js` and `journal.js` for changes. Rebuilding on macOS uses Node 20+, npm, SwiftUI and the WebP command line encoder `cwebp`.

```sh
cd Web
npm ci
npm run build
npx playwright install chromium webkit
npm test
```

The build renders two widths of each scene from [MonthArt.swift](../Jiminy/MonthArt.swift). The web edition uses the native fonts when present, with Kalam and Great Vibes as embedded fallbacks. Lucide supplies the line icons. License texts are included in the HTML. The tests use isolated browser profiles and sample dates and leave the user's journal untouched.
