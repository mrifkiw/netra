import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:netra/netra.dart';
import 'package:share_plus/share_plus.dart';

final Netra netra = Netra(
  onShare: Share.share,
  onExport: Share.share,
  password: '1234',
  environments: NetraEnvironments(
    all: const [
      NetraEnvironment('Development',
          shortName: 'DEV', details: 'https://dev.example.com'),
      NetraEnvironment('Staging',
          shortName: 'STG', details: 'https://staging.example.com'),
      NetraEnvironment('Production', details: 'https://api.example.com'),
    ],
    current: () => environment,
    // A real app also saves this and points its HTTP client to the server.
    onChange: (next) => environment = next.name,
  ),
  tabs: [
    ...NetraTab.defaults,
    NetraTab.entries(
      label: 'Changes',
      icon: Icons.edit_outlined,
      emptyTitle: 'Nothing sent yet',
      emptyBody: 'Requests that change something appear here.',
      where: (entry) =>
          entry is NetworkNetraEntry && entry.request.method != 'GET',
    ),
    NetraTab(
      label: 'Flags',
      icon: Icons.flag_outlined,
      builder: (_) => const FlagsTab(),
    ),
  ],
  tools: [
    NetraTool(
      label: 'Device',
      icon: Icons.phone_iphone_outlined,
      builder: (_) => const DeviceTool(),
    ),
  ],
  onRocketDoubleTapped: (context) {
    showDialog(
      context: context,
      builder: (context) {
        return const AlertDialog(
          title: Text(
            'onRocketDoubleTapped',
          ),
          content: Text(
            'This callback is useful when you want to quickly access some pages or perform actions without leaving the currently page (toggle theme, change language and etc.).',
          ),
        );
      },
    );
  },
  onRocketLongPressed: (context) {
    showDialog(
      context: context,
      builder: (context) {
        return const AlertDialog(
          title: Text(
            'onRocketLongPressed',
          ),
          content: Text(
            'This callback is useful when you want to quickly access some pages or perform actions without leaving the currently page (toggle theme, change language and etc.).',
          ),
        );
      },
    );
  },
);

String environment = 'Development';

void main() {
  // Read only when someone opens it in the console.
  netra.inspect(
    'Current user',
    () => {
      'id': 7,
      'name': 'Example User',
      'token': 'hidden by Netra',
      'roles': ['tester', 'editor'],
    },
  );
  WidgetsFlutterBinding.ensureInitialized();
  netra.captureErrors();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Netra Example',
      debugShowCheckedModeBanner: false,
      builder: netra.builder,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueGrey.shade900,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueGrey.shade900,
        brightness: Brightness.dark,
      ),
      navigatorObservers: [
        NetraNavigatorObserver(netra),
      ],
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  late final Dio _dio;

  @override
  void initState() {
    super.initState();

    _dio = Dio()
      ..interceptors.add(
        NetraDioInterceptor(netra),
      );
  }

  @override
  void dispose() {
    _dio.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Netra Example'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            NetraMagicalTap(
              netra: netra,
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const ListTile(
                  leading: Icon(Icons.touch_app_rounded),
                  title: Text('NetraMagicalTap'),
                  subtitle: Text(
                    'Tap 10 times to bring back a hidden button.',
                  ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Netra console'),
              subtitle: const Text(
                'Tap to open the console directly.',
              ),
              onTap: () {
                netra.openConsole();
              },
            ),
            const Divider(
              height: 40,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HTTP Requests',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: () async {
                    await _dio
                        .get('https://jsonplaceholder.typicode.com/posts');
                  },
                  child: const Text('GET'),
                ),
                FilledButton.tonal(
                  onPressed: () async {
                    await _dio.post(
                      'https://jsonplaceholder.typicode.com/posts',
                      data: {
                        'title': 'Netra Test Post',
                        'body': 'This is a test post body',
                        'userId': 1,
                      },
                    );
                  },
                  child: const Text('POST'),
                ),
                FilledButton.tonal(
                  onPressed: () async {
                    // Create dummy file
                    final tempDir = Directory.systemTemp;
                    final dummyFile = File('${tempDir.path}/dummy_upload.jpg');

                    // Write random bytes
                    await dummyFile
                        .writeAsBytes(List.generate(100, (i) => i % 255));

                    final formData = FormData.fromMap({
                      "title": "Dummy Post",
                      "description": "Testing multipart upload",
                      "user_id": 123,
                      "image": await MultipartFile.fromFile(dummyFile.path,
                          filename: "dummy_upload.jpg"),
                    });

                    await _dio.post(
                      'https://jsonplaceholder.typicode.com/posts',
                      data: formData,
                    );
                  },
                  child: const Text('POST With Multipart Body'),
                ),
                FilledButton.tonal(
                  onPressed: () async {
                    await _dio
                        .put('https://jsonplaceholder.typicode.com/posts');
                  },
                  child: const Text('PUT'),
                ),
                FilledButton.tonal(
                  onPressed: () async {
                    await _dio
                        .delete('https://jsonplaceholder.typicode.com/posts');
                  },
                  child: const Text('DELETE'),
                ),
              ],
            ),
            const Divider(
              height: 40,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Other logs',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () {
                    netra.database(
                      target: 'language',
                      value: 'en',
                      source: 'SharedPreferences',
                    );
                    netra.database(
                      target: 'settings',
                      value: {
                        'theme': 'dark',
                        'notifications': {'email': true, 'push': false},
                      },
                      source: 'SharedPreferences',
                    );
                  },
                  label: const Text('Write to database'),
                  icon: const Icon(Icons.storage_outlined),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      routeSettings: const RouteSettings(
                        name: '/test-dialog',
                      ),
                      builder: (BuildContext context) {
                        return const AlertDialog(
                          title: Text('Dialog'),
                          content: Text(
                            'Opening of this dialog was logged to Netra',
                          ),
                        );
                      },
                    );
                  },
                  label: const Text('Open dialog'),
                  icon: const Icon(Icons.open_in_new),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    try {
                      throw Exception('Exception');
                    } catch (e, s) {
                      netra.log(e, stackTrace: s);
                    }
                  },
                  label: const Text('Exception'),
                  icon: const Icon(Icons.error_outline),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => throw StateError('Nobody caught this'),
                  label: const Text('Uncaught error'),
                  icon: const Icon(Icons.bug_report_outlined),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    netra.log('Printed to console');
                  },
                  label: const Text('Plain log'),
                  icon: const Icon(Icons.print_outlined),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    netra.log('Storage is almost full',
                        level: NetraLevel.warning);
                  },
                  label: const Text('Warning'),
                  icon: const Icon(Icons.warning_amber_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class FlagsTab extends StatefulWidget {
  const FlagsTab({super.key});

  @override
  State<FlagsTab> createState() => _FlagsTabState();
}

class _FlagsTabState extends State<FlagsTab> {
  final _flags = {'New checkout': true, 'Dark maps': false};

  @override
  Widget build(BuildContext context) => ListView(
        children: [
          for (final flag in _flags.entries)
            SwitchListTile(
              title: Text(flag.key),
              value: flag.value,
              onChanged: (value) => setState(() => _flags[flag.key] = value),
            ),
        ],
      );
}

class DeviceTool extends StatefulWidget {
  const DeviceTool({super.key});

  @override
  State<DeviceTool> createState() => _DeviceToolState();
}

class _DeviceToolState extends State<DeviceTool> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('FCM token'),
            subtitle: const Text(
              'dJkH8Hs9_dKpQm2nLxY:APA91bGj8g_QxL3xJ2K9pQm2nLxYdJkH8Hs9_dKpQm2nLxY',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: TextButton(
              onPressed: () {},
              child: const Text('Copy'),
            ),
          ),

          // Cache size and clear button
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.storage_outlined),
            title: const Text('Local cache'),
            subtitle: const Text('100 MB'),
            trailing: TextButton(
              onPressed: () {},
              child: const Text('Clear All'),
            ),
          ),
        ],
      ),
    );
  }
}
