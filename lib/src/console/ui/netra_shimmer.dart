import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_motion.dart';
import 'package:netra/src/console/netra_theme.dart';

/// Grey lines where text will come, with a light that passes over them.
class NetraShimmer extends StatefulWidget {
  const NetraShimmer({Key? key}) : super(key: key);

  @override
  State<NetraShimmer> createState() => _NetraShimmerState();
}

class _NetraShimmerState extends State<NetraShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (NetraMotion.isReduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.colorScheme.outlineVariant;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, child) => ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) => LinearGradient(
              colors: [base, theme.cardColor, base],
              stops: const [.1, .5, .9],
              begin: Alignment(-1.5 + 3 * _controller.value, 0),
              end: Alignment(-.5 + 3 * _controller.value, 0),
            ).createShader(bounds),
            child: child,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final part in const [.4, 1.0, .8, .9])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FractionallySizedBox(
                    widthFactor: part,
                    child: Container(
                      height: 16,
                      decoration: BoxDecoration(
                        color: base,
                        borderRadius: NetraRadius.control,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
