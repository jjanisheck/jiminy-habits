# Journal history and iCloud sync

Jiminy stores each change separately in SwiftData. CloudKit syncs those changes to the user's private database. [Journal.swift](../Jiminy/Journal.swift) reconstructs a month from the records available on the device.

| Record | How Jiminy uses it |
| --- | --- |
| `Revision` | Defines a habit's name, icon, color, and availability from an effective month onward. |
| `Mark` | Checks or clears one habit on one date. |
| `DayMemory` | Saves the text for a date. Saving an empty string clears the entry. |
| `DailyScoreEdit` | Sets one score for a date. Zero clears it without changing the other graph. |
| `AssessmentEdit` | Preserves older monthly assessments for compatibility. The daily graphs use only daily scores. |

The latest timestamp wins for edits to the same item. When timestamps match, the record UUID breaks the tie consistently on every device. Independent changes can arrive in either order.

## Month boundaries

The app uses the local date and the Gregorian calendar. A month shows the most recent revision of each habit effective on or before that month. This carries habits forward even if the app stays closed for several months.

Removing a habit hides it and its marks starting in the current month. Earlier pages keep their original names, colors, and marks. Locked pages can still receive a delayed sync from a device that saved an edit while the month was current.

## Environments

The [SwiftData configuration](../Jiminy/JiminyApp.swift) uses the private database of `iCloud.com.janisheck.Jiminy`. A development-signed installation and a TestFlight installation connect to different environments. Deploying a schema copies its structure. It does not transfer journal entries between environments.

Use `-previewJournal` in Debug to see sample entries in memory. The `LOCAL_ONLY` compilation flag disables CloudKit for local tests.
