# Plan: Devahita console

Status: proposed, 2026-12-28.
Suggested branch: `feat/devahita-console`, from `main`.
Suggested version: 0.5.0.

**Risk: NORMAL.** Only the console's look and layout change. Storage, redaction
and the password check stay as they are, and no package is added.

The rules and all values are in
[Netra console design: Devahita](../design/devahita.md). This file says how to
build them.

## What changes for apps

- **The default look.** Without `theme`, the console uses Devahita instead of the
  app's theme. Apps that want the earlier look add one line:

  ```dart
  final netra = Netra(theme: Theme.of);
  ```

- `NetraColors` gets colours for each kind of entry. They are optional, so an app
  that already creates its own `NetraColors` still compiles.
- No other public API changes.

## Steps

Each step is one commit that works on its own.

### 1. Theme and tokens

- New `lib/src/console/netra_theme.dart`: the light and dark `ThemeData`, with the
  corner, space and size values.
- New `lib/src/console/netra_motion.dart`: times, the curve, and one function that
  returns `Duration.zero` for reduced motion.
- `lib/src/console/netra_colors.dart`: Devahita's success and warning, plus an icon
  and seat colour for each kind. Include them in `copyWith` and `lerp`.
- `lib/src/console/netra_shell.dart`: `themeOf` returns the custom theme or
  Devahita. Take the brightness from the app's `Theme`, or from the platform when
  there is none.
- `lib/src/console/netra_dashboard_screen.dart`: in `_openTool`, give the tool's
  content the app's own theme unless a custom `theme` is set.
- `netraCopy` in `netra_shell.dart`: no vibration with reduced motion.

Netra supports Flutter 3.16, so:

- Do not set `cardTheme` or `dialogTheme` in `ThemeData`. Their types differ
  between Flutter versions, so no single value compiles on all of them. Style
  those widgets directly.
- Do not use `Color.withValues`, which is newer. Use `withAlpha`.

### 2. Colourful icons

- New `lib/src/console/netra_icon_seat.dart`: the seat, given a kind or a level and
  a size.
- `netra_entry_tile.dart`: seat instead of the tag column; tag moves to the
  supporting line.
- `netra_dashboard_screen.dart`: icons in `_FilterChip`.
- `netra_entry_details_screen.dart` and `netra_live_values_screen.dart`: seat
  beside the title, and in the list of live values.

### 3. Gradients

- New `lib/src/console/netra_gradients.dart`: the four gradients, a widget that
  paints one, and a `ThemeExtension` that only the Devahita theme carries. Without
  it the widget paints nothing, and the theme's plain colour shows.
- Use it in the main app bar (`flexibleSpace`), `netra_button.dart`,
  `netra_auth_screen.dart` and the empty states.
- Set light status bar icons over the Samudra app bar.
- Wrap the floating button in a `RepaintBoundary`, so the host app does not
  repaint it.

### 4. Micro-interactions

- Build the table in the design document, one row at a time, with Flutter's
  implicit animations where possible.
- The list keeps its built rows in `_rows`. The highlight must therefore live in
  the row's own state and start only for entries that have just arrived, not for
  rows that scroll into view.
- `_FilterChip` already redraws only when its own number changes. Keep that.

### 5. Tablet layout

- New `lib/src/console/netra_panes.dart`: chooses one or two panes and lays them
  out. Width comes from `LayoutBuilder`, height from `MediaQuery.sizeOf`.
- `netra_entry_details_screen.dart`: split the content and its actions from the
  page, so the page and the right pane share them. Key the pane by entry, because
  its sections are prepared once per state.
- `netra_dashboard_screen.dart`: keep the chosen entry in a `ValueNotifier`. Each
  row listens to it and redraws only when its own selection changes. Rows are
  reused, so they must call a method that checks the layout at the time of the tap.
- `netra_live_values_screen.dart`: the same split. A value is still read only when
  it is chosen.
- `netra_strings.dart`: add the text for the empty pane.

### 6. Docs and release

- `README.md`: the new default look, `theme: Theme.of`, the icon colours and the
  tablet layout, with new screenshots in `res/`.
- `CHANGELOG.md`: list the default look under **Changed**.
- Set the version in `pubspec.yaml`.

Use the `impeccable` skill to review the look after steps 3 and 5.

## Tests

Add to the existing groups in `test/netra_test.dart`.

- **Theme:** Devahita by default in light and dark; `theme: Theme.of` gives the
  app's theme; a custom theme shows no gradient; a tool page keeps the app's theme
  and its extensions.
- **Contrast:** a unit test over every pair in the design document.
- **Icons:** each kind and level shows its icon, and its tag is still there as
  text.
- **Motion:** with reduced motion, every change is finished after one frame.
  `pumpAndSettle` ends on every screen, so nothing runs while idle.
- **Bursts:** 100 entries at once start no highlight.
- **Layout:** extend the existing "fits light, dark, large text…" test, which
  opens details as a page, with these sizes:

  | Size | Panes |
  |---|---|
  | 320 × 568, 700 × 330 (existing) | one |
  | 844 × 390, phone in landscape | one |
  | 507 × 1024, split screen | one |
  | 744 × 1133, small tablet | two |
  | 820 × 1180 and 1180 × 820 | two |
  | 820 × 1180 at text scale 2.0 | one |

- **Two panes:** tapping shows details without a new page or log entry; the choice
  survives rotation; opening the keyboard keeps two panes; new entries do not
  change the details; "Clear all" empties the pane.
- **Speed:** run `flutter test benchmark/netra_benchmark.dart` before and after on
  the same machine. No timing may be more than 10% slower.
- `flutter analyze` is clean, and the example app builds on Flutter 3.16 and on the
  latest version.

Check by hand on a phone and a tablet, in light and dark, with reduced motion on
and off.

## Decided

- **Gradient app bar** (2026-12-28): Samudra on the main list's bar only. Every
  other page keeps a plain bar.

## Not included

- Moving gradients. They need a shader, which every app using Netra would carry.
- Devahita's fonts and icon set. Both would add files or a package.
- A shared Devahita package. Netra keeps its own small copy of the values.
- Resizable panes and keyboard shortcuts.
