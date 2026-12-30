# Netra console design: Devahita

Status: built in 0.5.0, following [the plan](../plan/devahita-console.md), and
completed with Devahita's type, icons and components after
[a second plan](../plan/devahita-full.md).

These are the lasting rules for how the console looks, moves and adapts. The
values come from the Devahita design system. Those marked *Netra* were added
here, because Devahita has no value for that use.

## Principles

1. **Reading comes first.** Colour, gradients and motion never sit behind log
   text or JSON.
2. **Light.** No new package. The bundled fonts, icons and shader are about
   315 KB, and the icon files hold only the icons that are used.
3. **Works in any app.** Devahita is the default look, and an app can replace it.
4. **Colour is never alone.** Every coloured icon or status also has a word.

## Theme

- With no `theme`, the console uses Devahita, light or dark to match the app.
- `theme: Theme.of` gives today's behaviour, the app's own theme. Any other
  `ThemeData` still works.
- Gradients belong to the Devahita theme. With another theme, those areas use
  that theme's plain colours. The icon colours below stay.
- An app's own tool pages keep the app's theme inside the page. They may read
  theme extensions that Devahita does not have.

### Colours

| Role | Light | Dark | `ColorScheme` slot |
|---|---|---|---|
| Primary: actions, selection | `#0B2E59` | `#A8CBFF` | `primary` |
| On primary | `#F7F4EC` | `#0A2347` | `onPrimary` |
| Tint: supporting buttons, selected row | `#DFE7F1` | `#2C4D7B` | `secondaryContainer` |
| On tint | `#0B2E59` | `#E1EDFF` | `onSecondaryContainer` |
| Gold: accent only | `#E8B23A` | `#E8B23A` | `tertiary` |
| On gold | `#13233A` | `#33230A` | `onTertiary` |
| Ground: page, list and details | `#F7F4EC` | `#12263F` | `surface` |
| Surface: menus, inputs, round buttons, list groups | `#FFFFFF` | `#1B3453` | `ThemeData.cardColor` |
| Ink: main text | `#13233A` | `#F3F7FD` | `onSurface` |
| Soft: supporting text | `#44536A` | `#C0CEE1` | `onSurfaceVariant` |
| Edge: control outlines | `#5A6B82` | `#8FA6C3` | `outline` |
| Line: dividers | `#E6E0D2` | `#31496B` | `outlineVariant` |
| Success | `#1F6B42` | `#84E2B4` | `NetraColors.success` |
| Warning | `#854800` | `#FFCD75` | `NetraColors.warning` |
| Error | `#B0123C` | `#FFB4C0` | `error` |

Gold is never a text or button colour. Set every slot explicitly: a scheme made
from a seed colour does not give these values.

### Shape, space and type

- **Corners:** 12 for buttons, inputs, segments, status pills and snack bars; 16
  for cards, list groups and sheets; pills for filter chips; circles for icon
  seats and the buttons in a bar.
- **Space:** 4, 8, 12, 16, 20. Page margin 16. Touch targets at least 48 × 48.
- **Shadow:** only on what floats: the floating button and the "new entries"
  button.
- **Type:** Figtree. Password title 28, page titles 20, section titles, buttons
  and list rows 17, fields and chips 16, other text 15. The words of an empty
  state are in Comfortaa 17. An app's own theme keeps its own fonts.
- **Log rows are smaller:** 14 and 12, below Devahita's minimum of 15, because
  developers need many rows on screen. Nothing is smaller than 12, and all text
  follows the system text size.

### Code

What is code looks like code: monospace, 12.5, or 14 in a log row. That is JSON,
headers, URLs, stack traces, stored and live values, and the first line of a row
that shows a path, a storage key or a page name. It never stands on a gradient.
Log messages are sentences, so they use Figtree.

## Components

They are in `lib/src/console/ui/`. What Material can already draw this way is
styled in `NetraTheme` instead: buttons, chips, fields, list rows and snack bars.

| Component | Where |
|---|---|
| `NetraBar`: 68 high, round buttons | Every page |
| `showNetraSheet`: title, close button, rows | Menus, where there is one pane |
| `netraConfirm`: a sheet with two buttons | Changing the environment |
| `NetraSegments`: boxes that stack for large text | Response and request |
| `NetraListGroup`: rows on one card | Environments, live values |
| `NetraInfoRow`, `NetraStatusPill` | Facts about an entry |
| `NetraShimmer` | While a live value is read |

- With two panes a menu opens at its button, because a sheet would be far away.
- The sheet is not Material's, which fails in an app without Material.

## Gradients

Four of the six Devahita gradients have a place. They move on the password screen
and in empty states, and are still everywhere else.

| Gradient | Where | Text on it |
|---|---|---|
| Samudra | App bar of the main list, floating button | Ivory `#F7F4EC` |
| Samudra Bulir | Password screen, top panel | Ivory |
| Sawah | Icon seat of the "no problems" empty state | Ivory icon |
| Beras Samudra | Empty states and the empty tablet pane, light theme | Ink `#13233A` |

In the dark theme, empty states use Samudra instead of Beras Samudra. Panen and
Beras are not used: harvest colours have no meaning in a debug console.

| Gradient | Base, start to end | Highlight |
|---|---|---|
| Samudra | `#031933` `#062648` `#113159` `#183D6E` | `#7B93B4` |
| Samudra Bulir | `#021935` `#01254C` `#09305F` `#0D3C76` | `#EBBE67` |
| Sawah | `#001007` `#003618` `#1B643A` | `#87A24E` |
| Beras Samudra | `#F3F3F4` `#DEDFE2` `#E0E4E9` `#E9F0FA` `#CDDAED` | `#567298` |

- Draw the base as a `LinearGradient` and the highlight as a `RadialGradient`
  that fades out from the top end corner.
- Text and icons stay off the highlight. On the base colours, ivory has at least
  6.5:1 contrast and ink at least 11:1. A test keeps it above 4.5:1 on the faded
  highlight too, which large text can reach.
- **Moving:** a shader lets the colours drift for 14 seconds, slowing down until
  they rest, so an open page costs nothing. It draws one pixel for each logical
  pixel, 30 times a second. Its colours are the base and the highlight at 38%, so
  text stays readable. With reduced motion, or if the shader does not load, the
  still gradient shows.
- The app bar's own buttons sit at the top end corner, so there the highlight
  is at most 25% opaque. Elsewhere it is at most 38%.
- Never use a gradient behind the list, details, JSON, search, chips or buttons
  with text.

## Colourful icons

Each kind of entry has a round seat with a duotone Phosphor icon: lines over a
fill of 20%. The hue tells what
**kind** of entry it is. Green, amber and red are kept for **status**, so no
kind uses them.

| Kind | Icon (`NetraDuotone.`) | Light: icon on seat | Dark: icon on seat |
|---|---|---|---|
| Network | `arrows` | `#1F5FB4` on `#DCE9FB` *Netra* | `#9CC3F5` on `#1F4474` *Netra* |
| Logs | `text` | `#0B2E59` on `#DFE7F1` | `#E1EDFF` on `#2C4D7B` |
| Storage | `database` | `#0B6E75` on `#D8F0F1` *Netra* | `#7FD6DB` on `#164A55` *Netra* |
| Navigation | `signpost` | `#6A45B8` on `#EAE3F9` *Netra* | `#CDB8FF` on `#40376F` *Netra* |
| Live values | `braces` | `#13233A` on `#E8B23A` | `#33230A` on `#E8B23A` |

| Status | Icon | Light | Dark |
|---|---|---|---|
| Success | `check` | `#1F6B42` on `#E3F2EA` | `#84E2B4` on `#1C4A43` |
| Warning | `warning` | `#854800` on `#FFEFD2` | `#FFCD75` on `#4A3F2E` |
| Error | `cross` | `#B0123C` on `#FDE4E9` | `#FFB4C0` on `#52304A` |

All pairs have at least 5:1 contrast.

- **Row:** 36 seat with a 20 icon. It replaces the fixed column with the tag. The
  tag (`GET`, `WARN`, `DB`) starts the supporting line, so no words are lost.
- **Problem row:** a warning or error message uses the status seat. A failed
  request keeps its network seat, and its status code is red, as today.
- **Tab chips:** a 20 icon in the kind's colour. In a selected chip it takes
  the `onPrimary` colour.
- **Details:** the same seat, 44, beside the title.
- **Tools menu:** an app's own tools use the icon colour of Logs, as Netra cannot know what
  they mean.
- **Actions** use Phosphor's regular style. They stay one colour: back, copy, share, search and close. If
  everything is colourful, nothing stands out.
- Seats are hidden from screen readers, because the words say the same.

## Floating button

- 52 square, corner 16, Samudra gradient, 12 from the edges and the keyboard.
- **New problems:** a pill at the top end corner, 6 outside the button, in
  `error` with `onError` text and edge. Text 12, bold, up to `9+`. It grows with
  the system text size. The button's label says the same in words.

## Notch

Replaces the floating button where a pill can wrap the camera.

- **Where:** portrait, with a Dynamic Island or one centred camera hole. A wide
  notch, a corner camera, landscape and the web keep the button.
- **Island:** iOS does not report its place. It is estimated from the top inset
  (59 or more), so check it on every new iPhone.
- **Pill:** black with the dark theme's text in every app, 3 outside the cutout.
  40 to the left for the environment, 24 to the right for new problems, in the
  dark `error` colour. Text 12, bold. It does not follow the text size, as the
  clock and battery leave no room; the panel does.
- **Touch:** the closed pill can be touched up to 20 below the top inset,
  because iOS and Android may keep touches on the status bar for themselves.
- **Panel:** at most 360 wide and 70% high, corner 28. Environment, new problems,
  last request, "Open console". Not the request while the console is locked.
  A tap outside or back closes it.

## Micro-interactions

Something moves only because the user touched it or it just changed.
Curve: `Cubic(.16, 1, .3, 1)`.

| When | What happens | Time |
|---|---|---|
| A main or tonal button is pressed | Shrinks to 0.985 | 150 ms |
| The floating button is pressed | Shrinks to 0.94 | 150 ms |
| The first new problem is counted on the floating button | Number fades in and drops 8 | 200 ms |
| The floating button is let go after a drag | Slides to the side, as today | 250 ms |
| A tab is chosen | Chip colour blends | 200 ms |
| A tab's number changes | New number fades in | 200 ms |
| Entries arrive while at the top | Their tint fades out; rows do not slide | 350 ms |
| The "new entries" button appears | Fades in and drops 8 | 200 ms |
| Something is copied | Copy icon becomes a tick for 1.5 s, light vibration | 200 ms |
| A JSON row opens or closes | Arrow turns 90° | 150 ms |
| Tree/Text or Response/Request is switched | New content fades in | 150 ms |
| A live value is refreshed | Icon turns until the value is read | 600 ms a turn |
| The password is wrong | Field moves 6 sideways, twice | 300 ms |
| A sheet opens | Slides up | 300 ms |
| The notch opens or closes | Grows from the camera | 300 ms |
| An empty state or the password screen appears | Its gradient drifts, then rests | 14 s |
| An entry is chosen on a tablet | Row tint blends, details fade in | 200 / 150 ms |

- **Reduced motion:** with `MediaQuery.disableAnimations` or iOS's Reduce Motion
  on, every time above is zero and there is no vibration. The end state is the
  same.
- **Tab numbers** fade only when the last change was over a second ago.
- **Bursts:** if more than three entries arrive in one update, or the last
  highlight is still running, there is no highlight. A busy log must not flicker.
- **Nothing runs while idle.** No endless animation, except while a value is read, and none over the host app
  except while the floating button is touched.
- **Never wait for motion.** The content can be tapped straight away.
- Page changes keep the platform's own transition.

## Tablet layout

The layout follows the space the console gets, not the device type, so split
screen and foldables work too.

| Layout | When | What |
|---|---|---|
| One pane | Everything else | Today's phone layout |
| Two panes | Width ÷ text scale ≥ 720 and window height ≥ 480 | List and details side by side |

- Dividing by the text scale returns large text to one pane, where it fits.
- The height rule keeps a phone in landscape at one pane.
- Measure the height from the window, not from the space left above the keyboard.
  Otherwise typing in the search field would switch the layout.

```text
Two panes
┌──────────────────────────────────────────────────┐
│ ←  Netra            Samudra gradient          ⋮  │
├───────────────────┬──────────────────────────────┤
│ ● GET /items  200 │ ● GET                  ⧉  ⋮  │
│ ● WARN Slow query │   Status    200 OK           │
│ ● DB language=en  │   Duration  120 ms           │
│                   │                              │
│                   │   Body           View as text│
│ [All][Problems]…  │   ▾ items  [20]              │
│ [ Search ][Tools] │     ▸ 0  {4}                 │
└───────────────────┴──────────────────────────────┘
  38% of the width,    the rest
  320 to 420
```

- Tabs, search and tools stay at the bottom of the list pane, near the thumb.
- Tapping a row shows it in the right pane without opening a page. Its row keeps
  the tint. New entries never change what is shown.
- With nothing chosen, the right pane says "Choose an entry to see its details".
- The choice survives rotation. If the window becomes narrow, the list shows; if
  it becomes wide again, the same details return.
- After "Clear all" the right pane is empty. An entry dropped because the log is
  full stays open until another is chosen.
- Live values use the same two panes: names left, value right.
- An app's own tool opens as a full page, since its needs are unknown.
- An app's own tab has the full width and no search field. The chosen entry
  returns with the tabs that show entries.
- Facts and messages are at most 720 wide. JSON and code use the full pane.
- Snack bars float and are at most 480 wide. The password form stays at 480.

## Accessibility checklist

- Text has at least 4.5:1 contrast; icons and control outlines at least 3:1.
- Works at text scale 2.0 and at 320 wide.
- In two panes, focus goes through the list first and then the details. The
  chosen row is announced as selected.
- Right-to-left: panes, arrows and the gradient highlight mirror.
