import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the string table holds one locale, Arabic', () {
    final src = File('lib/core/l10n/strings.dart').readAsStringSync();
    Set<String> keysOf(String loc) {
      final start = src.indexOf("'$loc': {");
      if (start < 0) return <String>{};
      final end = src.indexOf('\n    },', start);
      final block = src.substring(start, end > 0 ? end : src.length);
      return RegExp(r"^      '([^']+)':", multiLine: true)
          .allMatches(block)
          .map((m) => m.group(1)!)
          .toSet();
    }

    // The owner's decision on 2026-12-13: this app is Arabic only, because
    // the stories are read in Arabic. A second table would be a table nobody
    // can reach, and the next agent would keep it in sync for nothing.
    expect(keysOf('ar'), isNotEmpty);
    expect(keysOf('en'), isEmpty);
    expect(RegExp(r"supportedLocales: const \[Locale\('ar'\)\]")
        .hasMatch(File('lib/app.dart').readAsStringSync()), isTrue);
  });
}
