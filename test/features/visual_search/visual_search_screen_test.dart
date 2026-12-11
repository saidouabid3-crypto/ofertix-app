import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ofertix/features/visual_search/visual_search_screen.dart';
import 'package:ofertix/models/product.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
);

class _SpanishFile extends AssetLoader {
  const _SpanishFile();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    return jsonDecode(File('assets/lang/es.json').readAsStringSync())
        as Map<String, dynamic>;
  }
}

Widget _screen({
  required ImageSearchFn search,
  required Future<XFile?> Function(ImageSource source) pickImage,
}) {
  return EasyLocalization(
    supportedLocales: const [Locale('es')],
    path: 'assets/lang',
    assetLoader: const _SpanishFile(),
    startLocale: const Locale('es'),
    fallbackLocale: const Locale('es'),
    saveLocale: false,
    child: Builder(
      builder: (context) => MaterialApp(
        locale: context.locale,
        supportedLocales: context.supportedLocales,
        localizationsDelegates: context.localizationDelegates,
        home: VisualSearchScreen(pickImage: pickImage, search: search),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('photo search is in Spanish and shows matches', (tester) async {
    Future<XFile?> pick(ImageSource source) async {
      return XFile.fromData(_png, name: 'photo.png', mimeType: 'image/png');
    }

    await tester.pumpWidget(
      _screen(
        pickImage: pick,
        search: (bytes, filename) async {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return [
            Product.fromMap({
              'name': 'OPPO Reno14 5G',
              'fullTitle': 'OPPO Reno14 5G, 12+512GB, Luminous Green',
              'price': 499,
              'currency': 'EUR',
            }, 'k1'),
          ];
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Búsqueda por foto'), findsOneWidget);
    expect(
      find.text('Haz o elige una foto para buscar ofertas parecidas.'),
      findsOneWidget,
    );
    expect(find.text('Take photo'), findsNothing);
    expect(find.text('Visual Search'), findsNothing);

    await tester.tap(find.text('Elegir foto'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(
      find.text('OPPO Reno14 5G, 12+512GB, Luminous Green'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      _screen(pickImage: pick, search: (bytes, filename) async => []),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hacer foto'));
    await tester.pumpAndSettle();
    expect(
      find.text('No hay productos que coincidan con esta foto.'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      _screen(
        pickImage: pick,
        search: (bytes, filename) async => throw Exception('offline'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elegir foto'));
    await tester.pumpAndSettle();
    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
