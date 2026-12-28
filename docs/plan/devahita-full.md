# Plan: the full Devahita in the console

Status: built, 2026-12-28, on the branch `feat/devahita-full`.

Different from the plan: buttons, chips, fields, list rows and snack bars are
styled in the theme instead of being new widgets, so an app's own theme still
replaces them. The moving gradients rest after 14 seconds. The colours needed no
addition. Figtree and Comfortaa are unchanged files; the icon files take 10 KB.

**Risk: HIGH.** It changes almost every console screen, and adds the first
bundled files to a package that other apps install.

## Goal

The console is built with Devahita's own components, type, icons and moving
gradients, not only its colours. Content that is code keeps looking like code.

## Rules

- **No new package.** Fonts, icons and the shader are bundled files.
- **Netra's own copy.** Components are written again here as `Netra…` widgets,
  internal to the package. There is no dependency on a shared Devahita package.
- **Only what the console uses.** No component is added without a screen for it.
- **Public files only.** Every font and icon has an open licence, kept beside it.
- **An app's own `theme` still wins.** The components then take their colours and
  font from that theme, with no gradients.
- **Flutter 3.16 still works.** Devahita uses newer APIs, such as `spacing` on
  `Row` and `WidgetState`. Those parts are rewritten, not copied.

## What stays code

These keep the monospace style, 12.5, on a plain ground. They never use Figtree,
a gradient or a decorative icon:

- JSON and text bodies, in the tree and as text
- Headers and query parameters
- URLs
- Stack traces
- Stored values, and live values that are data
- The first line of a log row when it is a path, a storage key or a route name

Log messages are sentences, so they use Figtree. Status codes, durations and
times use Figtree with figures of equal width.

## Type

| Use | Style |
|---|---|
| Page title | Figtree 20, semi-bold |
| Password screen title | Figtree 28, semi-bold |
| Buttons, fields, chips, settings rows | Figtree 16 to 17 |
| Supporting text outside the log | Figtree 15 |
| Empty states | Comfortaa 17 |
| Log row title | Figtree or code, 14 |
| Log row supporting line | Figtree 12 |

Devahita's minimum is 15. The log rows are the one exception, because developers
need many on screen. Devahita's heading font is left out, since it cannot be
published; Figtree takes its place.

## Components

| Netra today | Becomes | Where |
|---|---|---|
| `AppBar` | App bar at least 68 high with round buttons | All pages. The main list keeps its Samudra gradient |
| `FilledButton`, `TextButton` | Primary, secondary, ghost and danger button | Password, tools, sections, environments |
| `IconButton` | Round button, 48 | Everywhere |
| `ChoiceChip` | Filter chip, 48 high | Filters |
| `SegmentedButton` | Outlined segments | Request and response |
| `TextField` | Search bar; labelled field with its error below | Search; password |
| `ListTile` | List tile in a list group | Environments, live values |
| `NetraSection` | Section with a header and info rows | Details |
| `showMenu` | Bottom sheet; still a menu in two panes | Tools and share |
| `AlertDialog` | Confirm sheet | Changing the environment |
| `SnackBar` | Devahita's snack bar | Copied, cleared |
| Spinner | Shimmer | Loading a live value |
| Tag and status code | Status pill | Details only; rows stay dense |

Not used, because the console has nothing to show in them: photo slots, quotas,
stages, balance panel, bottom bar, progress sheet, selection field and grain bar.

## Icons

Phosphor replaces the Material icons: duotone in the seats, regular for actions.
About 30 are used, so only those go in a small font file. The full regular and
duotone files are about 1 MB together.

- Duotone icons are two glyphs, so a small widget draws them in two layers.
- `NetraTool.icon` stays an `IconData`. Apps keep passing any icon they like.

## Moving gradients

- **Where:** the password screen and the empty states. The log's app bar and the
  floating button stay still, because they are seen while reading or over the app.
- **How:** one shader, about 5 KB, loaded when first needed. Until then, or if it
  fails, the still gradient shows.
- **When:** only while visible and the app is in front. With reduced motion, it
  stays still.
- This replaces the rule "nothing runs while idle" for these two places. Both are
  screens without a log, so there is nothing to slow down.
- Text on them keeps at least 4.5:1 contrast at every moment of the movement.

## Weight

| File | Size |
|---|---|
| Figtree, four weights | about 163 KB |
| Comfortaa, regular | about 135 KB |
| Phosphor, about 30 icons | to measure; target under 30 KB |
| Shader | about 5 KB |

Netra has no bundled files today. Apps that install it carry these in release
builds too, even when Netra is off.

## Steps

Each step is one commit that passes all tests.

1. **Files:** add `fonts/` and `shaders/` with their licences, and list them in
   `pubspec.yaml`. First confirm the licence of each at its source.
2. **Base:** type styles in a new `netra_text.dart`; the missing colours, such as
   the pressed state, in `netra_colors.dart`; fonts in `netra_theme.dart`.
   Every value has a fallback from `ColorScheme` for an app's own theme.
3. **Components:** new `lib/src/console/ui/`, one file each, with tests.
4. **Icons:** the font, the duotone widget, and `netra_icon_seat.dart`.
5. **Screens**, one at a time: password, environments, live values, details, then
   the main list. The main list is last because it is the largest and the one
   where speed matters.
6. **Moving gradients.**
7. **Documents:** update [the design document](../design/devahita.md), the README
   with the added size, the screenshots and `CHANGELOG.md`.

## Tests

- The existing tests pass. Tests that look for a Material widget by type change to
  look for its label or meaning.
- Code content uses the monospace style on every screen in the list above, and
  no other text does.
- Every component: light, dark, an app's own theme, text scale 2.0, 320 wide,
  right-to-left, and its name and state for screen readers.
- Touch targets are at least 48 × 48.
- Moving gradients stop when hidden, in the background and with reduced motion.
- A missing shader shows the still gradient.
- The benchmark is no more than 10% slower than before.
- `flutter analyze` is clean, and the example builds on Flutter 3.16 and the
  current version. Compare the size of its release build before and after.
- No file, name or commit message mentions a company.

Check by hand on a phone and a tablet, in light and dark.
