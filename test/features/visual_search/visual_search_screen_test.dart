import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ofertix/features/visual_search/visual_search_screen.dart';
import 'package:ofertix/models/product.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
);

void main() {
  testWidgets('shows matches, an empty state, and an error', (tester) async {
    Future<XFile?> pick(ImageSource source) async {
      return XFile.fromData(_png, name: 'photo.png', mimeType: 'image/png');
    }

    await tester.pumpWidget(
      MaterialApp(
        home: VisualSearchScreen(
          pickImage: pick,
          search: (bytes, filename) async {
            await Future<void>.delayed(const Duration(milliseconds: 30));
            return [
              Product.fromMap({'name': 'Blue kettle', 'price': 18}, 'k1'),
            ];
          },
        ),
      ),
    );

    expect(
      find.text('Take or choose a photo to find similar deals.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Choose photo'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Blue kettle'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: VisualSearchScreen(
          pickImage: pick,
          search: (bytes, filename) async => [],
        ),
      ),
    );
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    expect(find.text('No matching products for this photo.'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: VisualSearchScreen(
          pickImage: pick,
          search: (bytes, filename) async => throw Exception('offline'),
        ),
      ),
    );
    await tester.tap(find.text('Choose photo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
