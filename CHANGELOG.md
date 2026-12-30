# Unreleased

**Changed**

* The console uses all of the Devahita design system: its type, icons, buttons, fields, sheets, list groups and status pills. An app's own `theme` still replaces the colours and fonts.
* Menus and questions open as a sheet from the bottom on phones.
* Code, such as JSON, headers, URLs and stack traces, keeps its monospace style.
* Netra now bundles fonts, icons and a shader of about 315 KB. Their licences are in `LICENSE`.

**Added**

* `builder: netra.builder` attaches Netra to the whole app in one line. The console is a layer above the app: it stays open when the app changes its pages, and navigator observers do not see it. `attach` still works.
* `Netra(tabs: ...)` sets the console's tabs and their order. `NetraTab` adds a tab with your own screen, and `NetraTab.entries` one with your own filter of the log.
* On phones with a Dynamic Island or a centred camera hole, the floating button is a pill around the camera. It shows the environment and the number of new problems, and opens a small panel. `Netra(notch: false)` keeps the button.
* `NetraEnvironment.shortName`, the text on that pill.
* `openConsole()` needs no context with `builder`, and `closeConsole()` closes it.
* The floating button shows how many problems are new, stays above the keyboard and keeps its place. `button.position` lets an app save it.
* `captureErrors()` records uncaught errors and passes them on.
* Gradients move on the password screen and in empty lists, then rest. They stay still with reduced motion.

**Fixed**

* The console kept its animations with Reduce Motion on iOS.
* The background of a tool's page stopped where its content ended.
* Calling `openConsole` twice opened the console twice.
* From a page with its own navigator, such as a tab, the console opened inside that page.
* `isOverlayAttached` stayed true after the button's navigator was gone.

# 0.5.0

**Breaking**

* The console has its own look, light or dark like the app, instead of the app's theme. Pass `theme: Theme.of` to keep the app's theme. `NetraColors` in the app's own theme counts only then.

**Added**

* A coloured icon for each kind of entry, in the list, the filters and the details. `NetraColors` holds the colours.
* Gradients on the main bar, the floating button, the password screen and empty lists.
* On tablets and other wide windows, the list and the details stand side by side, also for live values.
* `environments` lets the console switch the app to another server. The app does the switch.
* Small movements show what changed, such as a new entry or a copied text. They are off with reduced motion.

**Fixed**

* A menu opened away from its button when the keyboard was up.

# 0.4.0

**Added**

* JSON bodies, storage values and navigation arguments open as a tree. Tap a value to copy it, or press and hold any row to copy that part. "View as text" shows the selectable text.
* `inspect()` shows live values of the app in the console, read only when opened.

# 0.3.0

**Changed**

* The console is one list, newest first, with filters, search and tools at the bottom. It replaces the tabs.
* It uses the app's theme, in light and dark. Pass `theme` for another one.
* Tapping an entry opens it, and a long press copies it.
* The list stays still while you read further down, and tells you how many new entries wait.
* `customTab` is deprecated. Use `tools`.
* A stack trace is kept in `PlainNetraEntry.stackTrace`, no longer inside `message`.

**Added**

* `NetraStrings` to translate every text in the console.
* `NetraLevel` for messages, and a "Problems" filter for warnings, errors and failed requests.
* The floating button can be hidden from the console and stays hidden. `button.isHidden` lets the app save that choice, and `floatingButton: false` turns the button off.
* Clearing the console can be undone.

**Faster**

* An open console redraws in less than half the time, and long bodies are laid out only as you scroll.

**Fixed**

* The floating button did not show when attached with a navigator key's context.
* The console also opens in apps without Material.

# 0.2.0

**Breaking**

* Requests are kept as a summary by default. Use `networkCapture: NetraNetworkCapture.full` for the query, headers and bodies.
* `logs` is now a `NetraLogs`. Use `clear()` instead of setting `logs.value`. Listeners are told once per frame, not on every entry.
* `NavigatorNetraEntry` keeps route names and arguments, not the routes.
* `ignorePassword` now works. It had no effect before, so debug and profile builds no longer ask for the password unless you set it to `false`.
* `network()` no longer adds each part of a request as an extra log entry.
* Needs Flutter 3.16 and Dart 3.2.

**Added**

* `NetraRedactor` hides secrets before anything is stored.
* `enabled`, `maxContentLength`, `lock()`, `unlock()` and `isLocked`, and a lock button in the console.
* Failed requests show their reason and duration.

**Faster**

* Bodies are formatted only when a request is opened, and lists are searched only when you search.
* Adding an entry no longer copies the whole list.

**Fixed**

* A full log dropped the newest entry instead of the oldest.
* The password screen could not be closed, and showed the password as you typed.
* The console stayed unlocked until the app restarted.
* Requests and closed pages were kept in memory.
* Logging while widgets were being built could break the open console.
* An opened log entry closed, or another one opened, when a new entry arrived.
* `*` was removed from storage values, and long route names overflowed.
* Copy cURL failed on bodies that are not JSON.
* The ten-tap gesture worked only once.

# 0.1.0

* Forked from [Logarte](https://github.com/kamranbekirovyz/logarte) 1.6.0 and renamed to Netra. Behaviour is unchanged.
* The old `Logarte*` class names still work as deprecated aliases and will be removed in the next release.

The entries below are from Logarte, before the fork.

# 1.6.0

* Added a button in the console to hide or show the floating button.

# 1.5.0

* Added pretty-printing support for Dio `FormData` (multipart) request bodies in the network inspector. Thanks to [@izzuddin012](https://github.com/izzuddin012) for the contribution!

# 1.4.1

* Fixed `No ScaffoldMessenger widget found` crash when using `CupertinoApp`.

# 1.4.0

* Added `onExport` parameter to the `Logarte` instance to export all logs as a shareable text. Your QA will think you are a wizard!
* Improved the network entry shareable text too.

# 1.3.0

* Redesigned the `AppBar` of the console dashboard for more breathing space.
* Added clear all logs button as an action in the `AppBar`.

# 1.2.2

* Added "Show more" & "Show less" button for logs with more than 5 lines. Thanks to [@Captured-Heart](https://github.com/Captured-Heart) for the feature request!

# 1.2.1

* Fixed scrolling exceptions on desktop platforms. Thanks to [@karelklic](https://github.com/karelklic) for the contribution!

# 1.2.0

* Added "Copy cURL" to the network log entry details screen.

## 1.1.0

* Added back button to the console when it was launched without the floating button. Thanks community!
* Update dio dependency version range to ensure compatibility.

## 1.0.0

* Hitting first stable release! 🎉 Logarte is now "readier" for production use.
* Fixed a bug where clicking floating button in network details page would stuck the console.

## 0.3.1

* Added `disableDebugConsoleLogs` parameter to disable logs in IDE's debug console (default is false).

## 0.3.0

* You can now pass a custom tab to the console.

## 0.2.4

* Improve database log's format and fix overflow issue on console.

## 0.2.3

* Fix stack trace not being shown on logs.

## 0.2.2

* You can now drag the entry button to anywhere on the screen with edge snapping behavior.

## 0.2.1

* Simplified the docs.

## 0.2.0

* Simplify the logging method.
* Deprecated `logarte.info()` and `logarte.error()` methods. Use `logarte.log()` instead.
* Upgrade dependencies.
* Update example project.

## 0.1.6

* Fix images not being displayed in the documentation.

## 0.1.5

* Some improvements in the documentation.

## 0.1.4

* Fix links in the documentation.

## 0.1.3

* Added documentation for the package to release it on pub.dev.
* Upgrade dependencies to the latest versions.

## 0.1.2

* Added `LogarteMagicalTap` widget which tapped N times in a row will attach logarte to the screen.
* Implemented search functionality and improved overall interface of the console.

## 0.1.1

* Added `Logarte#onRocketLongPressed` and `Logarte#onRocketDoubleTapped` parameters and initial version of console logger.

## 0.1.0

* Initial release with `LogarteNavigatorObserver`, `LogarteDioInterceptor` and console as a graphical user interface.