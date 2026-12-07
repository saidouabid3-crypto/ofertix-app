import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'release_error_fallback.dart';

/// Builds one Home block in its own element.
///
/// A failure here becomes a small placeholder. The rest of the tab stays up,
/// because the exception never escapes this widget's [build].
class HomeSection extends StatelessWidget {
  const HomeSection({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    try {
      return builder(context);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'home section',
          context: ErrorDescription('while building a Home section'),
        ),
      );
      return ReleaseErrorFallback(message: error.toString());
    }
  }
}
