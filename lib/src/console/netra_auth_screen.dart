import 'package:flutter/material.dart';
import 'package:netra/netra.dart';
import 'package:netra/src/console/netra_theme_wrapper.dart';

T? ambiguate<T>(T? value) => value;

class NetraAuthScreen extends StatefulWidget {
  final Netra instance;

  const NetraAuthScreen(
    this.instance, {
    Key? key,
  }) : super(key: key);

  @override
  State<NetraAuthScreen> createState() => _NetraAuthScreenState();
}

class _NetraAuthScreenState extends State<NetraAuthScreen> {
  static bool _isLoggedIn = false;

  bool get isLoggedIn => _isLoggedIn;
  bool get _noPassword => widget.instance.password == null;

  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    widget.instance.button.setConsoleOpen(true);
  }

  @override
  void dispose() {
    _controller.dispose();
    if (!_isLoggedIn) {
      widget.instance.button.setConsoleOpen(false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NetraThemeWrapper(
      child: WillPopScope(
        onWillPop: () => Future.value(false),
        child: _isLoggedIn || _noPassword
            ? NetraDashboardScreen(widget.instance)
            : Scaffold(
                appBar: AppBar(
                  automaticallyImplyLeading: false,
                ),
                body: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: TextField(
                    autofocus: true,
                    controller: _controller,
                    onSubmitted: (_) => _onSubmit(),
                    decoration: const InputDecoration(
                      filled: true,
                      labelText: 'Password',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 8.0,
                      ),
                      border: UnderlineInputBorder(),
                      floatingLabelBehavior: FloatingLabelBehavior.auto,
                    ),
                  ),
                ),
                floatingActionButtonLocation:
                    FloatingActionButtonLocation.centerFloat,
                floatingActionButton: FloatingActionButton.large(
                  onPressed: _onSubmit,
                  child: const Icon(Icons.login),
                ),
              ),
      ),
    );
  }

  void _onSubmit() {
    if (widget.instance.password == _controller.text) {
      _isLoggedIn = true;
      _goToDashboard();
    } else {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Wrong password'),
        ),
      );
    }
  }

  void _goToDashboard() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => NetraDashboardScreen(widget.instance),
        settings: const RouteSettings(name: '/netra_dashboard'),
      ),
    );
  }
}
