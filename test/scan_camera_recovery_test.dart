import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/features/scan/scan_screen.dart';

class _ScanTranslations extends AssetLoader {
  const _ScanTranslations();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {
    'scan.title': 'Scanner',
    'scan.cameraPermission': 'Allow camera in Settings',
    'scan.retryCamera': 'Retry camera',
    'scan.manualBarcode': 'Enter barcode',
    'scan.unavailable': 'Camera unavailable',
    'scan.hint': 'Point at the barcode',
  };
}

void main() {
  testWidgets('camera permission can be retried without leaving scanner', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const method = MethodChannel(
      'dev.steenbakker.mobile_scanner/scanner/method',
    );
    const events = MethodChannel(
      'dev.steenbakker.mobile_scanner/scanner/event',
    );
    final messenger = tester.binding.defaultBinaryMessenger;
    var requests = 0;
    var cameraStarts = 0;
    messenger.setMockMethodCallHandler(events, (_) async => null);
    messenger.setMockMethodCallHandler(method, (call) async {
      switch (call.method) {
        case 'state':
          return 2;
        case 'request':
          return ++requests > 1;
        case 'start':
          cameraStarts++;
          return <String, Object>{
            'textureId': 4,
            'numberOfCameras': 1,
            'currentTorchState': -1,
            'size': {'width': 640.0, 'height': 480.0},
          };
        default:
          return null;
      }
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(method, null);
      messenger.setMockMethodCallHandler(events, null);
    });

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en')],
        startLocale: const Locale('en'),
        path: 'ignored',
        assetLoader: const _ScanTranslations(),
        saveLocale: false,
        child: Builder(
          builder: (context) => MaterialApp(
            locale: context.locale,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            home: const ScanScreen(),
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(requests, 1);
    expect(cameraStarts, 0);
    expect(find.text('Allow camera in Settings'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byIcon(Icons.cameraswitch_rounded), findsNothing);
    final retry = find.byKey(const ValueKey('scan-retry-camera'));
    await tester.tap(retry);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(requests, 2);
    expect(cameraStarts, 1);
    expect(retry, findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    // A one-camera device with no torch has no unusable camera actions.
    expect(find.byIcon(Icons.cameraswitch_rounded), findsNothing);
    expect(find.byIcon(Icons.flash_on_rounded), findsNothing);
    expect(find.byIcon(Icons.flash_off_rounded), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
