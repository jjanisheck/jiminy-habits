# Jiminy in a browser

[Download Jiminy.html](https://github.com/jjanisheck/jiminy-habits/raw/refs/heads/main/Web/Jiminy.html) · [Screenshot gallery](../Previews/README.md) · [Watch the tutorial](../README.md#watch-a-month-in-jiminy) · [See the source file](Jiminy.html)

## Open your first page

**On a website**, open Jiminy in your usual browser and bookmark it. Use a regular window so you can return to the journal later. On a phone, rotate the device to change the layout.

**For offline use**, save `Jiminy.html` to a folder you’ll keep and open it in a browser. The file includes every illustration, font, style and control. On GitHub, open [Jiminy.html](Jiminy.html) and choose **Download raw file**. Keep the `.html` extension. If you already have the website open, choose **drive icon → Save a blank HTML copy**.

Open the **drive icon → How to use Jiminy** for a quick guide inside the app. The drive icon sits next to **+** in the upper right.

## Choose your typeface

Open the **drive icon** and select a style under **Journal typeface**. The page updates immediately. Choose **Done** to see the whole month.

[Preview the font picker](../Previews/Font-Pairs.png). Fraunces + Figtree is the default.

| Month, year and editor titles | Dates, notes and controls | Preview |
| --- | --- | --- |
| Fraunces | Figtree | [View in Safari](../Previews/Web-Fraunces.png) |
| Bricolage Grotesque | Geist | [View in Safari](../Previews/Web-Bricolage.png) |
| Newsreader | Instrument Sans | [View in Safari](../Previews/Web-Newsreader.png) |
| Caprasimo | Sometype Mono | [View in Safari](../Previews/Web-Caprasimo.png) |

The preview links show the same sample month in Safari. All four choices work offline. The journal always uses a dark background. Your browser remembers your choice separately from your journal and its backups.

## Using the journal

- Use **+** to add a one-word habit. Choose a color and icon. Select the icon above the column to edit that habit. Six columns expand to seven or eight as needed. After eight habits, use the small arrow beside **NOTE** to change groups.
- Click a habit cell with a mouse to mark it. On touchscreens, tap a cell to open a larger checklist for the day. The arrows inside the checklist change the date.
- Write a memory under **NOTE**, just to the right of the date. Select **RATING** or **SLEEP** on the same row to enter both scores. The [lines and dots](../Previews/Score-Colors.png) run from green at 5 (best) to red at 1. Select a score again to clear it.
- Tap the date number to highlight a row. Use the month arrows at the top to view earlier months. Your previous page locks at local midnight on the first. Active habits carry over with no checkmarks.
- Compare a sample month in [phone portrait](../Previews/Web-Portrait.png) and [landscape](../Previews/Web-Landscape.png). Tap a clipped memory to read it in full. When rows are short, use the day arrows in the checklist and score editor for precise selection.

## Keeping your journal

Jiminy keeps entries in the current browser profile’s local storage. It makes no requests to upload your journal. The website and a downloaded file have separate storage, and neither syncs with the Apple app. Browsers handle [storage for local files](https://developer.mozilla.org/en-US/docs/Web/API/Window/localStorage#description) differently. Keep using the same file, location and browser profile.

Choose the **drive icon** in the top right for these options.

- **Export journal backup** saves every month to a plain-text JSON file. Keep backups private. Export regularly and before moving or renaming the HTML, changing browsers or clearing site data.
- **Restore journal backup** checks the file and asks for confirmation before replacing the local journal, including locked months.
- **Full screen** hides browser controls where supported. Use the same menu or Escape to return.
- **Save a blank HTML copy** downloads the app without entries. Opening it in the same storage area can still display the existing journal.

Private browsing sessions may lose data on close. If saving is blocked, Jiminy displays a warning and lets you export your session. A storage error while saving leaves the previous journal intact.

## Move from the website to your Desktop

1. On the website, choose **Export journal backup** and **Save a blank HTML copy** from the drive menu. Keep both downloads.
2. Put `Jiminy.html` in its permanent location and open it. If a journal appears there already, export a separate backup before continuing.
3. Choose **Restore journal backup**, select the JSON from step 1 and confirm. Check a familiar date, then close and reopen the file to verify your entries.

Use the same export and restore steps to go back to the website or move to another browser. Restoring replaces the destination journal. Changes made in two copies do not merge.

## If your journal looks empty

Check whether you opened the website or the file, which browser profile you selected, and whether the file moved. Return to the original location before restoring a backup. A blank HTML download contains no personal entries. If storage was cleared, use your most recent JSON backup.

## Sharing Jiminy on Janisheck.com

The only file needed is [Web/Jiminy.html](Jiminy.html). Never upload a journal backup. Choose one or both of these options for the site.

- **Offer a download.** Save the file as `Jiminy.html` alongside the page that links to it. A same-site link such as `<a href="./Jiminy.html" download>Download Jiminy for offline use</a>` lets visitors save their own copy.
- **Let visitors use it online.** Serve the same file as `index.html` over HTTPS on a dedicated subdomain, for example `jiminy.janisheck.com`. Link to it from the main site. Use a stable address and serve the file unchanged, without analytics or other scripts. No database or application server is required.

Pages on the same [web origin](https://developer.mozilla.org/en-US/docs/Web/API/Web_Storage_API) share local storage. A dedicated subdomain separates visitors’ journals from scripts elsewhere on the main website. Moving the app to another origin requires a backup transfer.

Before sharing the link, use a test profile to mark a habit, reload the page and check the mark. Download the HTML and a backup, then verify that you can restore the entry offline.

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

The build renders two widths of each scene from [MonthArt.swift](../Jiminy/MonthArt.swift). It embeds all eight [journal fonts](../Docs/Artwork.md#journal-fonts) and the Lucide icons with their licenses.

Tests use isolated browser profiles and sample dates. They check font selection, layout and journal behavior in WebKit and Chromium. In Safari, compare the page with the [reference preview](../Previews/Web-Fraunces.png). The month and year should stay on one line, with the violet highlight at the same height in the journal and both charts.
