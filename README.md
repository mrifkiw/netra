# netra

In-app debug console and logger for Flutter apps.

Netra (Sanskrit for "eye") is a fork of [Logarte](https://github.com/kamranbekirovyz/logarte) by Kamran Bekirov. The screenshots below are from the original project.

## 📦 Features
- 🚀 **In-app console**: Monitor your app inside your app
- 🔒 **Access control**: Optional password protection
- 🙈 **Redaction**: Passwords and tokens are hidden before anything is stored
- 📡 **Network inspector**: Track API calls and responses
- 📁 **Storage monitor**: Track local storage operations
- 📤 **Copy & export**: Share debug logs with your team
- 📄 **Curl command**: Copy cURL command for API requests

## 📱 Screenshots

|Console|API Request|Password|
|---|---|---|
|<img width="200" src="https://github.com/mrifkiw/netra/blob/main/res/s1.png?raw=true"/>|<img width="200" src="https://github.com/mrifkiw/netra/blob/main/res/s2.png?raw=true"/>|<img width="200" src="https://github.com/mrifkiw/netra/blob/main/res/s3.png?raw=true"/>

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

### Enable the debug console

#### In debug mode

Ideally, you should attach the floating button to the widget tree, then click it to open the debug console. This is the preferred way because you don't know when you'll need it and sometimes you might need to go back and forth many times. So, it's better to have it on the UI always.

```dart
@override
void initState() {
  super.initState();
  
  netra.attach(
    context: context,
    visible: kDebugMode,
  );
}
```

This will attach the floating button when in debug mode.

#### Without the floating button

There are two other ways to open the console. Set a password if anyone outside your team can reach it: Netra hides common secrets, but logs can still contain personal data.

##### Hidden gesture trigger

`NetraMagicalTap` is a widget that attaches the floating button to the UI when tapped 10 times. Wrap any non-tappable widget, keep it secret, and make sure you've set a password while initializing.

```dart
NetraMagicalTap(
  netra: netra,
  child: Text('App Version 1.0'),
)
```

##### Manual trigger

Open the console from anywhere, for example from a shake gesture or a hidden settings item:

```dart
netra.openConsole(context);
```

Different from the `.attach(context)` method, this will directly open the console (password page if set, else the console itself).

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

### Add custom debug tab

While initializing, you can pass a custom tab widget to the `Netra` instance. This tab will be shown in the console.

This is useful when you want to add a custom tab to the console, for example, to change the environment, copy device's FCM token, clear local cache, etc.

```dart
final Netra netra = Netra(
  ...
  customTab: const MyCustomTab(),
  ...
);
```


## 🕹️ Example

See the complete [example](https://github.com/mrifkiw/netra/blob/main/example/lib/main.dart) in this repository.

## 📄 License

MIT, see [LICENSE](LICENSE). Original work copyright Kamran Bekirov.
