import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shots.dart';

void main() {
  setUpShots();
  shot(
    'snackbar',
    () => Scaffold(
      body: Builder(builder: (c) => Center(child: TextButton(onPressed: () => ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Saqlandi.'))), child: const Text('ochish')))),
      bottomNavigationBar: NavigationBar(selectedIndex: 0, destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Bosh'),
        NavigationDestination(icon: Icon(Icons.grid_view_outlined), label: 'Biletlar'),
        NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profil'),
      ]),
    ),
    after: (t) => t.tap(find.text('ochish')),
  );
}
