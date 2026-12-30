# netra

In-app debug console and logger for Flutter apps.

Netra (Sanskrit for "eye") is a fork of [Logarte](https://github.com/kamranbekirovyz/logarte) by Kamran Bekirov.

## 📦 Features
- 🪟 **One line to attach**: A layer above your app, with a count of new problems on its button
- 🚀 **In-app console**: One list of everything that happens, with filters and search near your thumb
- 🎨 **Easy to read**: A coloured icon for each kind of entry, in light and dark, or with your app's own theme
- 📐 **Phone and tablet**: List and details side by side where there is room
- 🔒 **Access control**: Optional password protection
- 🙈 **Redaction**: Passwords and tokens are hidden before anything is stored
- 📡 **Network inspector**: Track API calls and responses
- 📁 **Storage monitor**: Track local storage operations
- 🌳 **Tree viewer**: Open JSON one level at a time, and copy any part of it
- 🔎 **Live values**: See the current user, settings or anything else your app registers
- 🔀 **Environments**: Switch the app between servers from the console
- 📤 **Copy & export**: Share debug logs with your team
- 📄 **Curl command**: Copy cURL command for API requests

## 📱 Screenshots

|Console|API Request|Password|
|---|---|---|
|<img width="200" src="https://github.com/mrifkiw/netra/blob/main/res/s1.png?raw=true"/>|<img width="200" src="https://github.com/mrifkiw/netra/blob/main/res/s2.png?raw=true"/>|<img width="200" src="https://github.com/mrifkiw/netra/blob/main/res/s3.png?raw=true"/>|

<img width="620" src="https://github.com/mrifkiw/netra/blob/main/res/s4.png?raw=true"/>

## 🪚 Usage

### Add to pubspec.yaml

```yaml
dependencies:
  netra:
    git:
      url: https://github.com/mrifkiw/netra.git
      ref: main
```

Then run `flutter pub get`.

### Initialize

Create a global `Netra` instance:

```dart
final Netra netra = Netra(
    // Protect with password
    password: '1234',
    
    // Skip password in debug mode (default: skipped unless in release mode)
    ignorePassword: kDebugMode,

    // Turn everything off, for example in production (default is true)
    enabled: true,

    // Share network request
    onShare: (String content) {
      Share.share(content);
    },

    // To have logs in IDE's debug console (default is false)
    disableDebugConsoleLogs: false,

    // Add shortcut actions (optional)
    onRocketLongPressed: (context) {
      // e.g: toggle theme mode
    }
    onRocketDoubleTapped: (context) {
      // e.g: change language
    }
);
```

### Look and texts

The console has its own look, light or dark like your app. To use your app's theme instead, or to translate the texts:

```dart
final Netra netra = Netra(
  theme: Theme.of, // or any other ThemeData
  strings: const NetraStrings(title: 'Konsol', search: 'Cari'),
);
```

Netra brings its own fonts, icons and a shader, about 315 KB in your app. They are bundled, so nothing is downloaded and no package is added. With your own `theme`, the console uses your fonts.

The status colours and the icon colour of each kind of entry come from `NetraColors`. To change them, add `NetraColors.light.copyWith(...)` to the extensions of the theme you pass. Gradients belong to the console's own look and do not show with another theme. Your own tools keep your app's theme.

On a tablet, or in any window that is wide enough, the list and the details stand side by side. With reduced motion turned on in the system, nothing in the console moves.

### Attach it to your app

Add one line to your app:

```dart
MaterialApp(
  builder: netra.builder,
  home: const HomePage(),
)
```

It is the same for `MaterialApp.router`, `CupertinoApp` and `WidgetsApp`. If you already have a builder, put yours inside:

```dart
builder: (context, child) => netra.builder(context, MyWrapper(child: child!)),
```

The floating button now shows on every page in debug and profile builds. Drag it where you like. It stays above the keyboard, and shows how many warnings, errors and failed requests came since you last opened the console.

Netra lives in a layer above your app, with a navigator of its own. The console therefore stays open when your app changes its pages, and your navigator observers do not see it.

#### The notch

On a phone with a Dynamic Island or one centred camera hole, the button is a black pill around the camera instead. It shows the environment, if you [list them](#switch-the-environment), and how many problems are new. Tap it for a small panel with the last request and a button that opens the console. With a password, the panel leaves out the request until the console is unlocked.

iOS and Android may keep touches on the status bar for themselves, so the pill also reacts to a tap just below it. The pill cannot be dragged. Other phones, tablets and landscape keep the floating button. To have the button everywhere, use `Netra(notch: false)`.

There is room for about four letters, so give long names a short one: `NetraEnvironment('Staging', shortName: 'STG')`. Without it, Netra uses the first letters.

#### Release builds

The button does not show in release builds until you ask for it, with `netra.attach()` or with ten taps on a `NetraMagicalTap`. Set a password if anyone outside your team can reach it: Netra hides common secrets, but logs can still contain personal data. To turn everything off, use `Netra(enabled: false)`.

`NetraMagicalTap` can wrap any widget that has no tap of its own:

```dart
NetraMagicalTap(
  netra: netra,
  child: Text('App Version 1.0'),
)
```

#### Open the console yourself

From anywhere, without a context, for example from a shake gesture or a push message:

```dart
netra.openConsole();
netra.closeConsole();
```

To have no button at all, use `Netra(floatingButton: false)`. Ten taps on a `NetraMagicalTap` then open the console.

#### Hide the floating button

Choose "Hide floating button" in the console's menu. It then stays hidden until you show it from the same menu or with ten taps on a `NetraMagicalTap`.

Netra adds no storage package, so this choice and the button's place last until the app restarts. To keep them longer, save them yourself:

```dart
netra.button.isHidden.value = prefs.getBool('hide_netra') ?? false;
netra.button.isHidden.addListener(() {
  prefs.setBool('hide_netra', netra.button.isHidden.value);
});
```

`netra.button.position` works the same way.

#### Without the builder

`attach` and `openConsole` also work without `builder`, if you give them a context below your app's navigator:

```dart
netra.attach(context: context, visible: kDebugMode);
netra.openConsole(context);
```

The button and console then belong to that navigator. The console closes if your app replaces its pages, and the button goes away with the navigator.

#### Moving from `attach` to `builder`

- Your own tools, and `onChange` of the environments, now run in the console's navigator. To leave the console, call `netra.closeConsole()`.
- What a router provides to its pages, such as `GoRouter.of(context)`, is not found from a tool. Use the router object itself.

### Record uncaught errors

```dart
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // First set up your crash reporter, if you have one.
  netra.captureErrors();
  runApp(const App());
}
```

Netra adds errors that nothing caught to "Problems", then passes them on, so your crash reporter still gets them.

### Log network requests

#### With Dio

```dart
dio.interceptors.add(NetraDioInterceptor(netra));
```

That's it? Yes, that's it. Now, all the network requests will be logged in both the debug and the graphical console.

By default Netra keeps a summary: method, URL without its query, status, time and size. To keep the query, headers and bodies too, with secrets hidden:

```dart
final Netra netra = Netra(
  networkCapture: NetraNetworkCapture.full,
);
```

#### With other HTTP clients


```dart
// After your HTTP request:
netra.network(
  request: NetworkRequestNetraEntry(
    method: 'POST',
    url: endpoint,
    headers: headers,
    body: body,
  ),
  response: NetworkResponseNetraEntry(
    statusCode: response.statusCode,
    headers: response.headers,
    body: response.body,
  ),
);
```

### Hide sensitive data

Netra hides values before it stores them, so search, copy, cURL and export never see them. It recognises common key names, such as `password`, `access_token` and `Authorization`, and sign-in tokens inside text. It cannot recognise personal data by itself, so add your own:

```dart
final Netra netra = Netra(
  redactor: NetraRedactor(
    keys: ['email', 'phone'],
    patterns: [RegExp(r'\b\d{16}\b')],
  ),
);
```

### Log messages

```dart
netra.log('Button clicked');
```

This will log messages in both your IDE's debug console and the in-app netra console.

Give a message a level, or a stack trace, which makes it an error. Warnings, errors and failed requests are listed together under "Problems".

```dart
netra.log('Storage is almost full', level: NetraLevel.warning);
netra.log(error, stackTrace: stackTrace);
```

### Track navigation

```dart
MaterialApp(
  navigatorObservers: [NetraNavigatorObserver(netra)],
)
```

### Track storage operations

```dart
netra.database(
  target: 'language',
  value: 'en',
  source: 'SharedPreferences',
);
```

### Show live values

Register a value to see what it is right now. It is read only when someone opens it from the Tools button, and its secrets are hidden first:

```dart
netra.inspect('Current user', () => session.user?.toJson());
netra.inspect('Settings', () async => settings.readAll());
```

Maps and lists are shown as a tree. Other objects show their `toString()`, so pass `toJson()`.

The reader, and everything it uses, stays in memory until you remove it. For a value that belongs to one page, remove it when the page closes:

```dart
late final VoidCallback _remove;

@override
void initState() {
  super.initState();
  _remove = netra.inspect('Cart', () => cart.toJson());
}

@override
void dispose() {
  _remove();
  super.dispose();
}
```

### Switch the environment

List the environments of your app, and the console shows them under Tools. Netra asks before it switches, but your app does the work: save the choice, point your HTTP client to the new server, and sign out if the accounts differ.

```dart
final Netra netra = Netra(
  environments: NetraEnvironments(
    all: const [
      NetraEnvironment('Staging', details: 'https://staging.example.com'),
      NetraEnvironment('Production', details: 'https://api.example.com'),
    ],
    current: () => config.environment,
    onChange: (next) async {
      await prefs.setString('environment', next.name);
      dio.options.baseUrl = next.details!;
    },
  ),
);
```

If `onChange` throws, the console shows the error. Read the saved choice when your app starts, as Netra stores nothing. In builds that reach users, leave `environments` out or set a password.

### Choose the tabs

`tabs` holds all tabs of the console, in order. Add your own, leave some out or change the order. The console opens with the first one.

```dart
final Netra netra = Netra(
  tabs: [
    NetraTab.all,
    NetraTab.problems,
    NetraTab.network,

    // Your own screen.
    NetraTab(
      label: 'Flags',
      icon: Icons.flag_outlined,
      builder: (context) => const FlagsTab(),
      badge: changedFlags, // optional, a ValueListenable<int>
    ),

    // Your own filter of the log, with a count and search.
    NetraTab.entries(
      label: 'Payments',
      icon: Icons.payment,
      color: Colors.teal, // optional
      where: (entry) =>
          entry is NetworkNetraEntry && entry.request.url.contains('/payments'),
      emptyTitle: 'No payments yet', // optional
    ),
  ],
);
```

To only add tabs, start with `...NetraTab.defaults`. A tab with your own screen is built when it is first chosen and keeps its state until the console closes. It has your app's theme, and the full width on a tablet. `where` runs for every entry each time something is logged, so keep it quick.

### Add your own tools

A tool opens as a page of its own, for what you need less often than a tab.

Add screens of your own, for example to copy the device's FCM token or clear the local cache. They open from the Tools button in the console.

```dart
final Netra netra = Netra(
  tools: [
    NetraTool(
      label: 'Device',
      icon: Icons.settings_outlined,
      builder: (context) => const DeviceTool(),
    ),
  ],
);
```


## 🕹️ Example

See the complete [example](https://github.com/mrifkiw/netra/blob/main/example/lib/main.dart) in this repository.

## 📄 License

MIT, see [LICENSE](LICENSE). Original work copyright Kamran Bekirov.
