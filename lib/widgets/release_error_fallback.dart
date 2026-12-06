import 'package:flutter/material.dart';

/// Release stand-in for the framework's grey error box.
///
/// The default box grows up to 100,000px when its parent height is unbounded,
/// which is what a sliver gives its children. One broken card then paints the
/// whole Home tab grey. This fallback stays one short row and does not touch
/// theme or localization, so it cannot throw while it is being built.
class ReleaseErrorFallback extends StatelessWidget {
  const ReleaseErrorFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: double.infinity,
      height: 72,
      child: Center(
        child: Icon(Icons.error_outline, color: Color(0xFF6A7F7B), size: 22),
      ),
    );
  }
}
