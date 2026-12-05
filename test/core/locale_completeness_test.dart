import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const locales = ['es', 'en', 'fr', 'ar'];

  Map<String, String> load(String folder, String code) {
    final file = File('$folder/$code.json');
    final raw = jsonDecode(file.readAsStringSync());
    return _flatten(raw);
  }

  for (final folder in ['assets/lang', 'lib/lang']) {
    test('$folder has the same keys and real translations', () {
      final tables = {
        for (final code in locales) code: load(folder, code),
      };
      final keys = tables['es']!.keys.toSet();
      for (final code in locales) {
        expect(tables[code]!.keys.toSet(), keys, reason: '$code keys');
      }

      for (final code in locales) {
        for (final entry in tables[code]!.entries) {
          final value = entry.value.trim();
          expect(value, isNotEmpty, reason: '$code ${entry.key}');
          expect(value, isNot(entry.key), reason: '$code ${entry.key}');
          expect(value, isNot('HotDeals'), reason: entry.key);
        }
      }

      const spanishLeftInEnglish = [
        'Tu asistente inteligente de compras',
        'Pregunta que quieres comprar',
        'No funciona',
        'Funciona',
        'Reintentar',
      ];
      for (final phrase in spanishLeftInEnglish) {
        expect(
          tables['en']!.values,
          isNot(contains(phrase)),
          reason: phrase,
        );
        expect(
          tables['fr']!.values,
          isNot(contains(phrase)),
          reason: phrase,
        );
      }
      expect(tables['fr']!['home.globalOnline'], isNot('Online global'));
      expect(tables['en']!['home.hotDeals']!.toLowerCase(), contains('hot'));
      expect(tables['en']!['home.hotDeals'], isNot('HotDeals'));

      final arabic = RegExp(r'[\u0600-\u06FF]');
      final latinWord = RegExp(r'[A-Za-zÀ-ÿ]{4,}');
      const allowed = {
        'alvenook',
        'firebase',
        'cloudinary',
        'amazon',
        'redis',
        'email',
        'home',
        'sell',
        'reels',
        'reel',
      };
      for (final entry in tables['ar']!.entries) {
        if (arabic.hasMatch(entry.value)) continue;
        final words = latinWord
            .allMatches(entry.value)
            .map((match) => match.group(0)!.toLowerCase())
            .where((word) => !allowed.contains(word));
        expect(words, isEmpty, reason: 'untranslated ${entry.key}: ${entry.value}');
      }
    });
  }
}

Map<String, String> _flatten(dynamic node, [String prefix = '']) {
  final out = <String, String>{};
  if (node is Map) {
    node.forEach((key, value) {
      final next = prefix.isEmpty ? '$key' : '$prefix.$key';
      if (value is Map) {
        out.addAll(_flatten(value, next));
      } else if (value is String) {
        out[next] = value;
      }
    });
  }
  return out;
}
