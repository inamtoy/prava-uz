// iOS LaunchImage (P, belgisiz) — Flutter'dagi LogoPainter bilan aynan bir xil chiziladi.
// Qayta yaratish: flutter test tool/launch_images_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/widgets/launch_intro.dart';

void main() {
  test('LaunchImage 1x/2x/3x (288 pt)', () async {
    const dir = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';
    for (final (scale, name) in [(1.0, 'LaunchImage.png'), (2.0, 'LaunchImage@2x.png'), (3.0, 'LaunchImage@3x.png')]) {
      File('$dir/$name').writeAsBytesSync(await renderLaunchLogoPng(scale));
    }
  });
}
