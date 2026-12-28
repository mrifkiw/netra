import 'package:flutter/material.dart';

/// Text that starts with [maxLines] lines and can be opened in full.
class ExpandableText extends StatefulWidget {
  /// Shown in bold before [text].
  final String? title;
  final String text;
  final TextStyle? style;
  final int maxLines;

  const ExpandableText({
    Key? key,
    this.title,
    required this.text,
    this.style,
    this.maxLines = 5,
  }) : super(key: key);

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  /// More than fits in the collapsed lines; laying out the rest is wasted.
  static const _collapsedLength = 1000;

  bool _isExpanded = false;

  TextSpan get _span {
    final text = widget.text;
    return TextSpan(
      children: [
        if (widget.title != null)
          TextSpan(
            text: widget.title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        TextSpan(
          text: _isExpanded || text.length <= _collapsedLength
              ? text
              : text.substring(0, _collapsedLength),
        ),
      ],
    );
  }

  bool _exceeds(BuildContext context, double maxWidth) {
    if (widget.text.length > _collapsedLength) return true;
    final painter = TextPainter(
      text: TextSpan(
        style: DefaultTextStyle.of(context).style.merge(widget.style),
        children: [_span],
      ),
      maxLines: widget.maxLines,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: maxWidth);
    final exceeds = painter.didExceedMaxLines;
    painter.dispose();
    return exceeds;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: Alignment.topLeft,
            child: Text.rich(
              _span,
              style: widget.style,
              maxLines: _isExpanded ? null : widget.maxLines,
              overflow: _isExpanded ? null : TextOverflow.ellipsis,
            ),
          ),
          if (_isExpanded || _exceeds(context, constraints.maxWidth))
            _buildButton(),
        ],
      ),
    );
  }

  Widget _buildButton() {
    return Container(
      transform: Matrix4.translationValues(-12, 0, 0),
      child: TextButton(
        onPressed: () => setState(() => _isExpanded = !_isExpanded),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isExpanded ? 'Show less' : 'Show more',
              style: TextStyle(
                fontSize: 14,
                color: Colors.blue.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4.0),
            Icon(
              _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              size: 16.0,
              color: Colors.blue.shade600,
            ),
          ],
        ),
      ),
    );
  }
}
