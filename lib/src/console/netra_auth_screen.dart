import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_dashboard_screen.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_gradients.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/netra_theme.dart';
import 'package:netra/src/console/ui/netra_bar.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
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
  final FocusNode _focus = FocusNode();
  bool _isObscured = true;
  bool _isWrong = false;
  int _wrongs = 0;

  @override
  void initState() {
    super.initState();
    widget.instance.button.setConsoleOpen(true);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    widget.instance.button.setConsoleOpen(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final instance = widget.instance;
    if (!instance.isLocked) return NetraDashboardScreen(instance);
    final strings = instance.strings;

    return NetraShell(
      instance: instance,
      builder: (context) => Scaffold(
        appBar: const NetraBar(),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  NetraGradientBox(
                    NetraGradient.samudraBulir,
                    isMoving: true,
                    borderRadius: NetraRadius.card,
                    padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
                    child: Semantics(
                      header: true,
                      child: Text(
                        strings.passwordTitle,
                        style:
                            Theme.of(context).textTheme.headlineSmall!.copyWith(
                                  color: NetraGradient.samudraBulir
                                      .foregroundOf(context),
                                ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // The field says it too.
                  ExcludeSemantics(
                    child: Text(
                      strings.password,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(height: 8),
                  NetraRounds.shake(
                    count: _wrongs,
                    child: Semantics(
                      label: strings.password,
                      child: TextField(
                        controller: _controller,
                        focusNode: _focus,
                        autofocus: true,
                        obscureText: _isObscured,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.go,
                        onChanged: (_) {
                          if (_isWrong) setState(() => _isWrong = false);
                        },
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          errorText: _isWrong ? strings.wrongPassword : null,
                          suffixIcon: IconButton(
                            tooltip: _isObscured
                                ? strings.showPassword
                                : strings.hidePassword,
                            onPressed: () =>
                                setState(() => _isObscured = !_isObscured),
                            icon: Icon(
                              _isObscured ? NetraIcons.show : NetraIcons.hide,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  NetraPress(
                    child: FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 52),
                      ),
                      child: Text(strings.unlock),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    final isRight = widget.instance.unlock(_controller.text);
    setState(() {
      _isWrong = !isRight;
      if (!isRight) _wrongs++;
    });
    if (isRight) return;
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
    _focus.requestFocus();
  }
}
