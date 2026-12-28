# Plan: attach Netra like a layer of its own

Status: built, 2026-12-28, on `feat/attach`. Checks on real devices are still open.

**Risk: HIGH.** It takes part in the back button of every app that uses it, and
it changes which `BuildContext` an app's callbacks and tools receive.

## Goal

One line attaches Netra to the whole app. The button and console then live in a
layer above the app, not among its pages:

```dart
MaterialApp(
  builder: netra.builder,
  home: const HomePage(),
)
```

It is the same line for `MaterialApp.router`, `CupertinoApp` and `WidgetsApp`.
An app that already has a builder combines them:

```dart
builder: (context, child) => netra.builder(context, MyWrapper(child: child!)),
```

## What is wrong today

| Today | Effect |
|---|---|
| `attach` needs a context below the navigator, so it goes in the `initState` of a page | The button is missing until that page opens, such as during sign-in |
| The button lives in the app's navigator | If the app replaces its `MaterialApp`, the button disappears while `isOverlayAttached` still says true (tested) |
| The console is a page of the app | If the app resets its pages, such as on sign-out or a switch of environment, the console closes (tested) |
| | The app's own navigator observers, such as analytics, see the console's pages |
| Nothing checks whether the console is already open | Two calls, such as from two shakes, open it twice (tested) |
| `openConsole` uses the nearest navigator | From a page inside a tab, it opens inside that tab |
| `openConsole` needs a context | It is awkward to call from a shake or push handler |
| The button ignores the keyboard | It can end up behind the keyboard |
| The button always looks the same | Nobody knows that a request just failed |

## What we take from other tools

| Tool | Idea | In Netra |
|---|---|---|
| FLEX (iOS) | Its own window above the app. Only touches on its toolbar are taken; the rest go to the app | A layer above the app's navigator |
| FLEX | `showExplorer()` works from anywhere, with no argument | `netra.openConsole()` without a context |
| FLEX | The toolbar moves above the keyboard and remembers its place | The same for the button |
| Chucker (Android) | A notification summarises traffic while you use the app | A count of new problems on the button |
| LeakCanary (Android) | Almost no setup, and off in release builds | One line, and no button in release builds until asked for |

Not taken: a real native window, system notifications and built-in shake
detection. They need native code, a permission or another package.

## API

```dart
Widget builder(BuildContext context, Widget? child);

Future<void> openConsole([BuildContext? context]);
void closeConsole();
void attach({BuildContext? context, bool visible = true});

/// Records uncaught errors as problems, then passes them on. Opt-in.
void captureErrors();

// On netra.button:
final ValueNotifier<Offset> position;
final ValueListenable<int> newProblems;
```

- Existing calls still compile. Without `builder`, `attach` and `openConsole`
  work as today and still need a context.
- `openConsole()` with neither a builder nor a context fails an `assert` that
  says what to add. In release builds it does nothing.
- With `builder`, the button shows from the first frame in debug and profile
  builds. In release builds it stays away until `attach`, or ten taps on
  `NetraMagicalTap`. `floatingButton: false` and `isHidden` still win.
- When `enabled` is false, `builder` returns `child` and nothing else.

## Steps

### 1. The layer

New `lib/src/console/netra_host.dart`: a `Stack` with the app, the console when
open, and the button. The app keeps its place in the tree, so opening the
console never rebuilds it or loses its state.

- **Navigator:** the console gets its own, inside `HeroControllerScope.none`,
  because two navigators cannot share a hero controller. It starts with an empty
  transparent route and pushes `NetraAuthScreen` on it. When that route is
  popped, the layer closes. "Lock" and the back arrow then work unchanged.
- **App behind it:** `ExcludeFocus` and `ExcludeSemantics` while the console is
  open. Remove the keyboard's focus when it opens.
- **Back button:** the host listens with `didPopRoute`. In an app with a plain
  `Navigator`, Flutter asks `WidgetsApp` first, so back would close the app's
  page behind the console. The host therefore registers itself, then moves
  `WidgetsApp` behind it with `removeObserver` and `addObserver`. A prototype on
  Flutter 3.47 showed the fault without this and correct behaviour with it.
  Router apps should not need it, because their dispatcher registers after the host.
- **Android's predictive back:** while open, the host reports `canHandlePop:
  true` with a `NavigationNotification`, and holds back the app's own reports.
  When it closes, it sends the app's latest one again. Flutter 3.16 has this API.
- **Android's back gesture:** newer Flutter versions send it to every page that
  accepts it, not only the first. While the console is open, the host gives the
  app's current pages a `LocalHistoryEntry` for the moment Flutter asks, so they
  do not accept it.
- **Painting:** the app is not painted while the console covers it.
- **Several hosts:** the newest mounted host is used. When an app replaces its
  `MaterialApp`, the new host takes over the button.

### 2. Connect the API

- `lib/src/netra.dart`: add `builder` and `closeConsole`, make the contexts
  optional, and ignore `openConsole` while the console is open.
- `lib/src/console/netra_button_controller.dart`: prefer the host, and keep the
  current overlay as the fallback.
- Fallback fixes: use the root navigator, and correct `isVisible` when the
  overlay is gone.
- `lib/src/console/netra_button.dart`: `onRocketLongPressed` and
  `onRocketDoubleTapped` get a context from the app's root navigator, found when
  tapped. Without this, `showDialog(context)` in them would fail.

### 3. A more helpful button

- Stay above the keyboard (`viewInsets`) and return when it closes.
- Keep the position in the controller. Apps can save it as they save `isHidden`,
  since Netra stores nothing.
- Show the number of warnings, errors and failed requests since the console was
  last open, up to `9+`. Opening the console resets it. Screen readers hear it in
  the button's label. Use the `impeccable` skill for its look.

### 4. Uncaught errors

`captureErrors()` wraps `FlutterError.onError` and `PlatformDispatcher.onError`.
It logs the error, then calls the earlier handler and returns its answer, so
crash reporting keeps working. Calling it twice adds nothing. Apps call it after
they set up their crash reporter. This step can be left out without affecting
the others.

### 5. Docs

README: make `builder` the first way to attach, and move `attach(context:)` to
"Without the builder". Update the example, `CHANGELOG.md` and `NetraStrings`.

## Changes an app may notice after moving to `builder`

- In a `NetraTool` or `onChange`, `Navigator.of(context)` is the console's
  navigator. To close the console, call `netra.closeConsole()`.
- Objects a router provides below the builder, such as `GoRouter.of(context)`,
  are not found from a tool. Use the router object itself.
- The console stays open when the app resets its pages.

Apps that do not add `builder` see none of these.

## Tests

New `test/attach_test.dart`, for a plain navigator and for a router:

- The button shows on the first frame, above pages and dialogs, and survives a
  replaced `MaterialApp`.
- Touches beside the button reach the app.
- The console opens without a context, opens once, and stays open when the app
  resets its pages. The app's observers see nothing.
- Back closes details, then the console, and only then the app's page.
- The platform hears the right `canHandlePop` on open, on close, and when the app
  navigates behind the console.
- App state, scroll and text survive opening and closing.
- `showDialog` works from both button callbacks and from a tool.
- The button avoids the keyboard and keeps its position.
- The count rises, stops at `9+` and resets.
- `captureErrors` keeps earlier handlers and their answers.
- Off means only `child`. Without `builder`, the existing tests pass unchanged.

The release rule needs a release build of the example. Also check by hand:
predictive back on Android 16, a swipe back on iOS, and a screen reader.
Run the tests on Flutter 3.16 as well as the current version, plus
`flutter analyze` and the benchmark.

## Not included

- Inspecting widgets on screen, as FLEX does with views. It is a feature of its
  own, and this layer makes it possible later.
- Reopening the console at the page where it was closed.
- A separate no-op package. `enabled: false` covers it.
