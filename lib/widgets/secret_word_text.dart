import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Displays a secret word or phrase without ever breaking a single word
/// mid-letter across lines.
///
/// Single words scale down smoothly on one line via [FittedBox].
/// Multi-word phrases wrap cleanly between words, while keeping each word
/// intact on its own line.
class SecretWordText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const SecretWordText({
    super.key,
    required this.text,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = text.trim();
    final display = trimmed.isEmpty ? '???' : trimmed.toUpperCase();
    final tokens = display.split(RegExp(r'\s+'));

    final longestTokenLength = tokens.fold<int>(
      0,
      (longest, token) => max(longest, token.length),
    );
    final baseLetterSpacing = style.letterSpacing ?? 0.0;
    final effectiveStyle = longestTokenLength > 10
        ? style.copyWith(letterSpacing: min(baseLetterSpacing, 1.0))
        : style;

    if (tokens.length == 1) {
      return SizedBox(
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            tokens.first,
            maxLines: 1,
            softWrap: false,
            style: effectiveStyle,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final fontSize = effectiveStyle.fontSize ?? 32.0;
    final wordGap = (fontSize * 0.28).clamp(6.0, 12.0);

    return Wrap(
      alignment: WrapAlignment.center,
      runAlignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: wordGap,
      runSpacing: 2,
      children: tokens
          .map(
            (token) => FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                token,
                maxLines: 1,
                softWrap: false,
                style: effectiveStyle,
              ),
            ),
          )
          .toList(),
    );
  }
}
