import 'package:flutter/material.dart';
import 'package:prava_uz/screens/leaderboard.dart';

import 'shots.dart';

Map<String, dynamic> _data({bool empty = false, bool hidden = false, bool inTop = true}) => {
      'week_start': '2026-12-14',
      'week_end': '2026-12-20',
      'top': empty
          ? []
          : [
              for (var i = 1; i <= 10; i++)
                {'rank': i, 'name': ['Aziz', 'Malika', 'Jasur', 'Inomjon', 'Dilnoza', 'Bekzod', 'Sardor', 'Nilufar', 'Otabek', 'Shahnoza'][i - 1], 'correct': 420 - i * 17, 'is_me': inTop && i == 4},
            ],
      'me': hidden ? null : {'rank': inTop ? 4 : 37, 'correct': inTop ? 352 : 64},
      'my_correct': empty ? 0 : (inTop ? 352 : 64),
      'hidden': hidden,
      'participants': 312,
      'to_top': inTop ? 0 : 184,
    };

void main() {
  setUpShots();
  shot('leaderboard', () => Scaffold(appBar: AppBar(title: const Text('Reyting')), body: LeaderboardView(data: _data(), onSettings: () {})), height: 1100);
  shot('leaderboard-out', () => Scaffold(appBar: AppBar(title: const Text('Reyting')), body: LeaderboardView(data: _data(inTop: false), onSettings: () {})));
  shot('leaderboard-empty', () => Scaffold(appBar: AppBar(title: const Text('Reyting')), body: LeaderboardView(data: _data(empty: true, hidden: true), onSettings: () {}, onStart: () {})));
}
