import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The App Store fields in dev/store/app-store.md fit Apple's limits.
String _field(String doc, String heading) {
  final m = RegExp(
    '## ${RegExp.escape(heading)}[^\\n]*\\n+```\\n(.*?)\\n```',
    dotAll: true,
  ).firstMatch(doc);
  if (m == null) throw StateError('No "$heading" block in app-store.md');
  return m.group(1)!;
}

int _len(String s) => s.runes.length;

void main() {
  final doc = File('dev/store/app-store.md').readAsStringSync();
  final name = _field(doc, 'Name');
  final subtitle = _field(doc, 'Subtitle');
  final keywords = _field(doc, 'Keywords');

  test('name and subtitle are at most 30 characters', () {
    expect(_len(name), lessThanOrEqualTo(30), reason: name);
    expect(_len(subtitle), lessThanOrEqualTo(30), reason: subtitle);
    expect(name, 'Where Is My Bus SG: Bus Timing');
  });

  test('keywords: at most 100, no spaces after commas, none from the name', () {
    expect(_len(keywords), lessThanOrEqualTo(100));
    expect(keywords, isNot(contains(', ')));
    expect(keywords, isNot(contains(' ')));
    final nameWords = RegExp(
      r'[a-z]+',
    ).allMatches(name.toLowerCase()).map((m) => m.group(0)!).toSet();
    final words = keywords.split(',');
    for (final w in words) {
      expect(nameWords, isNot(contains(w)), reason: '"$w" is in the name');
    }
    expect(words.toSet(), hasLength(words.length), reason: 'repeated keyword');
  });

  test('promotional text at most 170, description at most 4000', () {
    expect(_len(_field(doc, 'Promotional text')), lessThanOrEqualTo(170));
    final description = _field(doc, 'Description');
    expect(_len(description), lessThanOrEqualTo(4000));
    expect(description, contains('Not an LTA app'));
  });

  test("What's New fits", () {
    expect(_len(_field(doc, "What's New")), lessThanOrEqualTo(4000));
  });

  group('Play (dev/store/play.md)', () {
    final play = File('dev/store/play.md').readAsStringSync();

    test('title at most 30, short at most 80, full at most 4000', () {
      expect(_len(_field(play, 'Play title')), lessThanOrEqualTo(30));
      expect(_len(_field(play, 'Short description')), lessThanOrEqualTo(80));
      final full = _field(play, 'Full description');
      expect(_len(full), lessThanOrEqualTo(4000));
      expect(full, contains('Not an LTA app'));
    });

    test('release notes at most 500', () {
      expect(_len(_field(play, 'Release notes')), lessThanOrEqualTo(500));
    });

    test('names no iOS-only feature', () {
      final full = _field(play, 'Full description');
      for (final ios in [
        'Siri',
        'Live Activity',
        'Dynamic Island',
        'Lock Screen',
        'iPhone',
      ]) {
        expect(full, isNot(contains(ios)), reason: ios);
      }
    });
  });
}
