import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Onest shrifti litsenziyasi (SIL OFL 1.1) roʻyxatga olinadi', () async {
    registerFontLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    final onest = entries.where((e) => e.packages.contains('Onest (shrift)')).toList();
    expect(onest, isNotEmpty);
    final text = onest.first.paragraphs.map((p) => p.text).join('\n');
    expect(text, contains('SIL OPEN FONT LICENSE Version 1.1'));
    expect(text, contains('Onest Project Authors'));
  });
}
