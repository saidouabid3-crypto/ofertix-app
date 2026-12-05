import 'package:flutter/material.dart';

/// Release stand-in for Flutter's grey [ErrorWidget].
///
/// A fixed-size icon stays small inside an unbounded list. A bounded slot,
/// such as a whole tab, gets a light canvas with the same icon centered.
class NeutralErrorFallback extends StatelessWidget {
  const NeutralErrorFallback({super.key});

  static const Color canvas = Color(0xFFF6F7F8);
  static const Color iconColor = Color(0xFF8B939C);

  @override
  Widget build(BuildContext context) {
    const icon = Icon(Icons.error_outline, color: iconColor, size: 28);
    return LayoutBuilder(
      builder: (context, constraints) {
        final bounded =
            constraints.hasBoundedWidth && constraints.hasBoundedHeight;
        if (!bounded) {
          return const SizedBox(width: 48, height: 48, child: icon);
        }
        return const ColoredBox(
          color: canvas,
          child: Center(child: icon),
        );
      },
    );
  }
}
