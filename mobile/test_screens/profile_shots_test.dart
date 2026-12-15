import 'package:prava_uz/api.dart';
import 'package:prava_uz/screens/profile.dart';

import 'fixtures.dart';
import 'shots.dart';

void main() {
  setUpShots();
  Api.instance.user = {'first_name': 'Inomjon', 'username': 'inomjon'};
  shot('profile', () => const ProfileScreen(), routes: {'/stats/': profileStats()}, height: 1500);
  shot('profile-empty', () => const ProfileScreen(), routes: {'/stats/': profileStats(empty: true)});
}
