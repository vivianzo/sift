# Design notes

Current direction: soft stone paper, slate ink, one dusty rose accent, and a classic serif for titles. Clean and quiet, so the photos stand out. The Figma file (Screens page) shows it; the clickable prototype (`prototype/index.html`) still uses the earlier cream and navy palette.

## Color

Sift is light mode only (`UIUserInterfaceStyle` is `Light` in `app/Info.plist`), so each color has one value.

| Swift (`Color.`) | Value     | Use                                   |
|------------------|-----------|---------------------------------------|
| `canvas`         | `#F0F0EE` | App background (stone)                |
| `paper`          | `#FFFFFF` | Cards                                 |
| `ink`            | `#3A4057` | Text, primary buttons                 |
| `highlight`      | `#B9858F` | Progress, hearts, selection, eyebrows |
| `hairline`       | `#E0E0DC` | Hairline borders                      |
| `muted`          | `#7A7883` | Secondary text                        |
| `dimmed`         | `#3A4057` at 82% | Behind an opened stack         |
| `accentColor`    | `#3A4057` | System tint: buttons, links, tab bar  |

Colors live in `Assets.xcassets`. Xcode generates the Swift names, so use `.foregroundStyle(.ink)` or `Color.canvas`.

Slate is the main color and rose is the accent. Other palettes we tried are on the Explorations page in Figma.

## Type

- **Cormorant Garamond Medium:** headings, moment titles, numbers. Italics carry the "cute" (captions, stickers). It gets thin below about 20 pt, so keep it to titles.
- **Manrope:** body and buttons.
- **IBM Plex Mono:** timestamps, coordinates, counts.

| Swift (`Font.`) | Face                             | Size | Scales like    |
|-----------------|----------------------------------|------|----------------|
| `displayLarge`  | Cormorant Garamond Medium        | 44   | `.largeTitle`  |
| `display`       | Cormorant Garamond Medium        | 32   | `.title`       |
| `heading`       | Cormorant Garamond Medium        | 24   | `.title2`      |
| `headingItalic` | Cormorant Garamond Medium Italic | 20   | `.title3`      |
| `bodyText`      | Manrope Regular                  | 15   | `.body`        |
| `bodyEmphasis`  | Manrope SemiBold                 | 15   | `.body`        |
| `label`         | Manrope SemiBold                 | 13   | `.subheadline` |
| `note`          | Manrope Regular                  | 12   | `.footnote`    |
| `mono`          | IBM Plex Mono Regular            | 11   | `.caption`     |

Font files and their licenses (SIL Open Font License) are in `app/sift/Resources/Fonts/`. Each file must also be listed under `UIAppFonts` in `app/Info.plist`, or iOS won't load it.

## Shape

- Radii stay small: `Radius.small` 3 (chips, thumbnails), `Radius.medium` 6 (buttons, photos), `Radius.large` 10 (cards).
- Spacing steps (`Spacing`): `xxs` 3 (gaps between photos), `xs` 6, `sm` 8, `md` 12, `lg` 16, `xl` 20 (screen margins, gaps between cards), `xxl` 24, `xxxl` 32.
- Use hairline borders, not shadows. Stacked photos too: each photo in a pile gets a paper edge and a hairline, so the layers read without shading what's around them.

## Open questions

- The vault isn't working yet and needs a new direction.
- Quick pick or Compare as the default sorting style.
