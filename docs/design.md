# Design notes

Current direction: cream stationery, navy ink, one rose accent. Upscale but still cute. Open the prototype (`prototype/index.html`) to see it.

## Color

Sift is light mode only (`UIUserInterfaceStyle` is `Light` in `app/Info.plist`), so each color has one value.

| Swift (`Color.`) | Value     | Use                                   |
|------------------|-----------|---------------------------------------|
| `canvas`         | `#F5F0E8` | App background (cream)                |
| `paper`          | `#FFFDF8` | Cards                                 |
| `ink`            | `#1E2643` | Text, primary buttons                 |
| `highlight`      | `#C2607A` | Progress, hearts, selection, eyebrows |
| `hairline`       | `#E4DBCD` | Hairline borders                      |
| `muted`          | `#6F6E7C` | Secondary text                        |
| `dimmed`         | `#4B4A52` | Behind an opened stack                |
| `accentColor`    | `#1E2643` | System tint: buttons, links, tab bar  |

Colors live in `Assets.xcassets`. Xcode generates the Swift names, so use `.foregroundStyle(.ink)` or `Color.canvas`.

Navy is the main color and rose is the accent. The palette is still open for iteration (see backlog).

## Type

- **Instrument Serif:** headings, moment titles, numbers. Italics carry the "cute" (captions, stickers).
- **Manrope:** body and buttons.
- **DM Mono:** timestamps, coordinates, counts.

| Swift (`Font.`) | Face                    | Size | Scales like    |
|-----------------|-------------------------|------|----------------|
| `displayLarge`  | Instrument Serif        | 44   | `.largeTitle`  |
| `display`       | Instrument Serif        | 32   | `.title`       |
| `heading`       | Instrument Serif        | 24   | `.title2`      |
| `headingItalic` | Instrument Serif Italic | 20   | `.title3`      |
| `bodyText`      | Manrope Regular         | 15   | `.body`        |
| `bodyEmphasis`  | Manrope SemiBold        | 15   | `.body`        |
| `label`         | Manrope SemiBold        | 13   | `.subheadline` |
| `note`          | Manrope Regular         | 12   | `.footnote`    |
| `mono`          | DM Mono Regular         | 11   | `.caption`     |

Font files and their licenses (SIL Open Font License) are in `app/sift/Resources/Fonts/`. Each file must also be listed under `UIAppFonts` in `app/Info.plist`, or iOS won't load it.

## Shape

- Radii stay small: `Radius.small` 3 (chips, thumbnails), `Radius.medium` 6 (buttons, photos), `Radius.large` 10 (cards).
- Spacing steps (`Spacing`): `xxs` 3 (gaps between photos), `xs` 6, `sm` 8, `md` 12, `lg` 16, `xl` 20 (screen margins, gaps between cards), `xxl` 24, `xxxl` 32.
- Use hairline borders, not shadows. Stacked photos too: each photo in a pile gets a paper edge and a hairline, so the layers read without shading what's around them.

## Open questions

- The vault isn't working yet and needs a new direction.
- Quick pick or Compare as the default sorting style.
