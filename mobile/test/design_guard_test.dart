import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Dizayn qoidalari: ranglar faqat theme.dart tokenlaridan, eski uslub qoldiqlari yo'q.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.replaceAll('\\', '/').endsWith('lib/theme.dart'));

  test('Ekran va widgetlarda qattiq rang yo\'q (faqat AppColors)', () {
    final bad = <String>[];
    final hex = RegExp(r'Color\(0x|Color\.fromARGB|Color\.fromRGBO|\bColors\.(?!transparent\b)[a-z]');
    for (final f in files) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (hex.hasMatch(lines[i])) bad.add('${f.path}:${i + 1}: ${lines[i].trim()}');
      }
    }
    expect(bad, isEmpty);
  });

  test('Eski uslub qoldiqlari yo\'q', () {
    final old = RegExp(r'\bLimitSign\b|\bbarlow\(|Barlow|Manrope|JetBrains');
    final bad = [
      for (final f in files)
        if (old.hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(bad, isEmpty);
  });
}
