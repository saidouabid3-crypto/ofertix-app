import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Release stand-in for the framework's grey error box.
///
/// The default box grows up to 100,000px inside a scroll view, so one broken
/// section paints the whole Home tab. This row stays short. A long-press
/// reveals the exception text so it can be screenshotted.
class ReleaseErrorFallback extends StatefulWidget {
  const ReleaseErrorFallback({super.key, this.message = ''});

  final String message;

  @override
  State<ReleaseErrorFallback> createState() => _ReleaseErrorFallbackState();
}

class _ReleaseErrorFallbackState extends State<ReleaseErrorFallback> {
  bool _showMessage = false;

  @override
  void initState() {
    super.initState();
    final text = widget.message.trim();
    if (text.isNotEmpty) {
      debugPrint('Alvenook section error: $text');
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message.trim();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onLongPress: message.isEmpty
            ? null
            : () => setState(() => _showMessage = true),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Color(0xFF6A7F7B),
                size: 22,
              ),
              const SizedBox(height: 6),
              const Text(
                'No se pudo mostrar esta sección',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF3E5551),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_showMessage && message.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF10211E),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
