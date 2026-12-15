import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/screens/topics.dart';

import 'fixtures.dart';
import 'shots.dart';

void main() {
  setUpShots();
  shot('topics', () => const TopicsScreen(), routes: {'/topics/': topicsList()});
  shot('topics-filter-empty', () => const TopicsScreen(), routes: {'/topics/': [for (final t in topicsList()) {...t, 'progress': 0}]},
      after: (t) async {
    final chip = find.textContaining('Tugallangan', findRichText: true);
    await t.ensureVisible(chip);
    await t.tap(chip);
  });
  shot('topics-empty', () => const TopicsScreen(), routes: {'/topics/': <Object>[]});
}
