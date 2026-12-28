import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_dashboard_screen.dart';
import 'package:netra/src/console/netra_theme_wrapper.dart';
import 'package:netra/src/netra.dart';

/// Asks for the password when there is one, then shows the console.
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
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.instance.button.setConsoleOpen(true);
  }

  @override
  void dispose() {
    _controller.dispose();
    widget.instance.button.setConsoleOpen(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.instance.isLocked) return NetraDashboardScreen(widget.instance);

    return NetraThemeWrapper(
      child: Scaffold(
        appBar: AppBar(leading: const BackButton()),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: TextField(
            autofocus: true,
            obscureText: true,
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
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: FloatingActionButton.large(
          onPressed: _onSubmit,
          child: const Icon(Icons.login),
        ),
      ),
    );
  }

  void _onSubmit() {
    if (widget.instance.unlock(_controller.text)) {
      setState(() {});
    } else {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Wrong password')),
      );
    }
  }
}
