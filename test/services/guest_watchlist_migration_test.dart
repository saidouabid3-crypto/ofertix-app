import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/services/guest_watchlist_migration.dart';

void main() {
  test('keeps failed rows when other items migrated successfully', () async {
    var rows = <Map<String, dynamic>>[
      {'id': 'saved'},
      {'id': 'unavailable', 'name': 'Out of catalog'},
    ];
    await migrateGuestWatchlist(
      readLocal: () async => rows,
      writeLocal: (next) async {
        rows = next;
        return true;
      },
      sessionIsCurrent: () => true,
      save: (id) async {
        if (id == 'unavailable') throw StateError('offline');
      },
    );
    expect(rows, [
      {'id': 'unavailable', 'name': 'Out of catalog'},
    ]);
  });

  test(
    'stops uploads when account changes; keeps new and unconfirmed rows',
    () async {
      var rows = <Map<String, dynamic>>[
        {'id': 'saved'},
        {'id': 'pending'},
      ];
      final calls = <String>[];
      var current = true;
      await migrateGuestWatchlist(
        readLocal: () async => rows,
        writeLocal: (next) async {
          rows = next;
          return true;
        },
        sessionIsCurrent: () => current,
        save: (id) async {
          calls.add(id);
          rows = [
            ...rows,
            {'id': 'added'},
          ];
          current = false;
        },
      );
      expect(calls, ['saved']);
      expect(rows, [
        {'id': 'pending'},
        {'id': 'added'},
      ]);
    },
  );

  test('never clears local storage when all saves fail', () async {
    await migrateGuestWatchlist(
      readLocal: () async => [
        {'id': 'pending'},
      ],
      writeLocal: (_) async => throw StateError('unexpected clear'),
      sessionIsCurrent: () => true,
      save: (_) async => throw StateError('offline'),
    );
  });
}
