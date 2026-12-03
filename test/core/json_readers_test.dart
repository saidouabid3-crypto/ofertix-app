import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/json/json_readers.dart';

void main() {
  test('reads maps with non-string keys and ignores other shapes', () {
    expect(JsonReaders.asMap({'id': 1}), {'id': 1});
    expect(JsonReaders.asMap({1: 'a'}), {'1': 'a'});
    expect(JsonReaders.asMap('nope'), isNull);
    expect(JsonReaders.asMap(null), isNull);
  });

  test('reads item lists from a bare list or an envelope', () {
    expect(
      JsonReaders.asMapList([
        {'id': 'a'},
        'skip',
        {'id': 'b'},
      ]),
      [
        {'id': 'a'},
        {'id': 'b'},
      ],
    );
    expect(
      JsonReaders.asMapList({
        'items': [
          {'id': 'c'},
        ],
      }),
      [
        {'id': 'c'},
      ],
    );
    expect(JsonReaders.asMapList({'error': 'nope'}), isEmpty);
  });
}
