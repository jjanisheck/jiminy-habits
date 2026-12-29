# Artwork

[View the twelve seasonal headers](../Previews/Months.png). [MonthArt](../Jiminy/MonthArt.swift) draws each scene in SwiftUI and shades the sky behind the month title and controls. The [web build](../Web/Export.swift) renders the same scenes at two widths for offline use.

## Journal fonts

[Compare the four pairs](../Previews/README.md#browser). The month and year use the heading font. Dates and notes use the reading font, with weekdays and dates in regular weight. Fraunces + Figtree is the default.

[Typography.swift](../Jiminy/Typography.swift) loads the fonts from the app bundle. The Apple apps use TrueType files from [Google Fonts](https://github.com/google/fonts). The [browser build](../Web/bundle.mjs) embeds the Latin WOFF2 files from [Fontsource](https://fontsource.org/) in the HTML. Both versions work offline.

Each family includes its SIL Open Font License. Follow the links below to read the license for each font.

| Heading font | Reading font |
| --- | --- |
| [Fraunces](../Jiminy/Fonts/Fraunces-OFL.txt) | [Figtree](../Jiminy/Fonts/Figtree-OFL.txt) |
| [Bricolage Grotesque](../Jiminy/Fonts/BricolageGrotesque-OFL.txt) | [Geist](../Jiminy/Fonts/Geist-OFL.txt) |
| [Newsreader](../Jiminy/Fonts/Newsreader-OFL.txt) | [Instrument Sans](../Jiminy/Fonts/InstrumentSans-OFL.txt) |
| [Caprasimo](../Jiminy/Fonts/Caprasimo-OFL.txt) | [Sometype Mono](../Jiminy/Fonts/SometypeMono-OFL.txt) |

## Startup and icons

The [iOS launch storyboard](../Launch/LaunchScreen.storyboard) and the Mac startup view center the [Jiminy logo](../Jiminy/Assets.xcassets/Brand.imageset/Brand.png) on dark navy. The logo fits within 56% of the shorter usable edge, up to 320 points. The journal opens as soon as its store is ready. Use `-previewStartup` in a Debug build to inspect the layout without opening the store.

[Mac startup](../Previews/Startup-Mac.png) · [iPhone Duo](../Previews/Startup-iPhoneDuo.png) · [iPhone portrait](../Previews/Startup-iPhone.png) · [iPhone landscape](../Previews/Startup-Landscape.png) · [iPad portrait](../Previews/Startup-iPad.png) · [iPad landscape](../Previews/Startup-iPad-Landscape.png)

The [iPhone and iPad icon](../Jiminy/Assets.xcassets/AppIcon.appiconset/Phone1024.png) and [Mac icons](../Jiminy/Assets.xcassets/AppIcon.appiconset/) use the checkmark alone. The journal header draws a transparent checkmark over the monthly illustration. The original wordmark appears at startup. The built-in image generation tool created the app icon and the two earlier assets documented below.

**App icon prompt**

> Edit the supplied Jiminy iOS icon. Remove the word Jiminy and its curved underline completely. Keep the exact existing gradient rounded-square outline and enclosed checkmark, centered horizontally and vertically as a single enlarged mark occupying about 68 percent of the canvas width. Preserve their proportions, stroke thickness ratio, rounded ends, original cyan, purple, pink, orange and gold gradient placement, and smooth clean edges. Keep the original near-black midnight navy background running edge to edge. Deliver one square, opaque, flat 1024 × 1024 app icon. No text, letters, corner mask, shadow, border, glow, added elements or mockup.

## Earlier artwork

The previous design used a [transparent launch logo](../Jiminy/Assets.xcassets/LaunchLogo.imageset/LaunchLogo.png) and parchment. The dark design uses the original wordmark instead.

**Earlier launch logo prompt**

> Make a transparent-background version of this exact Jiminy logo for the center of a light parchment launch screen. Remove all dark navy background, including the inside of the check box, and change the cream letters of the word “Jiminy” to solid nearly black ink (#171322) for readability on light paper. Preserve the precise rounded lettering, the spelling “Jiminy”, the vivid gradient check, rounded square outline, colorful curved underline, and the original spacing, scale and placement. Flat, sharp-edged logo centered in the square. Transparent PNG with true alpha. No shadows, no glow, no border, no additional text, no paper or other background.

**Parchment artwork**

The built-in image generation tool created [Parchment.png](../Jiminy/Assets.xcassets/Parchment.imageset/Parchment.png) with this prompt.

> Generate a square, full-bleed, flat archival scan of completely blank, naturally aged 18th-century parchment like the material of the Declaration of Independence. Warm light honey ivory writing surface, subtle soft cloudy mottling, fine grain and fibers, a few tiny foxing speckles, irregular deeper amber aging concentrated very close to the edges. Keep the central 90% light and quiet for legible pencil writing. Paper fills the frame. No text, lines, markings, creases, graphics, torn holes, borders, shadows, or other objects.
