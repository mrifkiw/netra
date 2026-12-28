# Plan: live values and tree viewer

Status: proposed, 2026-12-28. Updated the same day for the console of 0.3.0.
Suggested branch: `feat/live-values`.

**Risk: NORMAL.** New UI and one small API. The redactor is reused unchanged,
nothing new is stored, and no package is added.

## Goal

- **Tree viewer:** open JSON one level at a time instead of reading one long
  block of text.
- **Live values:** let an app register values, such as the current user or
  feature flags, that Netra reads only when someone opens them.

Both ideas come from FLEX, an in-app debug library for iOS.

## API

```dart
final remove = netra.inspect('Current user', () => session.user?.toJson());

// The reader may be asynchronous.
netra.inspect('Settings', () async => settings.readAll());

// For a value that belongs to one page, call this in dispose().
remove();
```

```dart
VoidCallback inspect(String name, FutureOr<Object?> Function() read);
```

- Using the same name again replaces the earlier reader.
- The returned function removes only its own registration. A closing page
  therefore cannot remove the value of the page that replaced it.
- When `enabled` is false, nothing is registered and the returned function does
  nothing.
- A reader keeps whatever it captures in memory until it is removed. The API
  comment and README must say so.
- Maps and lists become a tree. Other objects show their `toString()`, so apps
  should pass `toJson()`.

## Behaviour

### Tree viewer

- Starts with the first level open. Closed maps and lists show their size, such
  as `{4}` or `[120]`.
- Tap a map or list to open or close it. Tap a single value to copy it. Long
  press any row to copy that whole part as JSON.
- Only open rows are in the list, and only rows on screen are built, so a large
  response stays smooth.
- Indentation stops growing after a few levels, so deep data still fits a phone.
- Text that contains a JSON map or list is decoded. Anything else, including
  JSON cut off by `maxContentLength`, is shown as text.
- Text selection is off inside the tree. The details page starts a selection on
  a long press, which would compete with copying a row.

### Live values

- Opened from the Tools menu, as a "Live values" item before the app's own tools,
  and only when at least one value is registered.
- The Tools button also shows when there are live values but no tools. That is
  decided when the console opens. The menu itself is made each time it opens.
- The item opens a page that lists names only. Opening a name reads the value
  and shows the tree, the time it was read, and Refresh and Copy buttons.
- Every value goes through `redactor.value(value, key: name)`, limited by
  `maxContentLength`, before it is shown.
- A reader that throws shows its error, also redacted. It never breaks the app
  or the console.
- Values are not added to the logs, search or export.

## Steps

### 1. Tree viewer

- New `lib/src/console/netra_json_tree.dart`: a widget that returns a sliver, so
  it can share a scroll view with other content.
- Copying uses `netraCopy` from `netra_shell.dart` and `prettyJson` from
  `object_extensions.dart`.
- Colours come from the theme, as in the rest of the console.

### 2. Details page

`lib/src/console/netra_entry_details_screen.dart` already shows every kind of
entry in one `CustomScrollView`, so the tree fits in as another sliver.

- Give `_Section` the original value next to its text. `_slivers` shows the tree
  when that value is a map or list, or text that contains one.
- This covers request and response bodies, storage values and navigation
  arguments at once. Bodies exist only with `NetraNetworkCapture.full`.
- Add a Tree/Text switch to those sections. Text is today's selectable view, and
  the section's copy button keeps copying everything.
- Headers, messages and stack traces stay as they are.

### 3. Live values

- New `lib/src/models/netra_inspector.dart`: the name and its reader.
- `lib/src/netra.dart`: add `inspect`.
- New `lib/src/console/netra_live_values_screen.dart`: the page with names and
  the page with one value, both inside `NetraShell`. Name their routes
  `/netra_live_values` and `/netra_live_value`, because routes starting with
  `/netra_` are not logged.
- `lib/src/console/netra_dashboard_screen.dart`: add the item to the Tools menu in
  `_Controls`, and show the button when there are live values.

### 4. Texts and docs

- `lib/src/console/netra_strings.dart`: add every new text, such as Live values,
  Refresh, Tree and Text, so apps can translate them.
- Update `README.md`, `CHANGELOG.md` and the example app.

Use the `impeccable` skill for the look of the tree and the live value pages.

## Tests

Follow the existing groups in `test/netra_test.dart`.

- Tree: opens and closes, copies one value and a whole part, handles empty maps
  and lists, and falls back to text for invalid JSON.
- Tree: a list of 1,000 items builds only the rows near the screen.
- Details: bodies, storage values and navigation arguments open as a tree, and
  the switch shows the selectable text.
- Live values: not read until opened, read again on Refresh, and able to wait
  for an asynchronous reader.
- Live values: a sensitive name or nested key is hidden, and an error is shown
  with its secrets hidden.
- Registration: the same name replaces, an old remover leaves the new value
  alone, and nothing is registered when Netra is off.
- Tools menu: right with live values only, tools only, both and neither.
- The new pages are not logged, and are added to the existing test for light,
  dark, large text, small screens and apps without Material.
- Existing tests, `flutter analyze` and the benchmark still give good results.

## Not included

- Editing values, automatic refresh, and search inside the tree.
- Reading objects without `toJson()`: Flutter has no runtime reflection.
