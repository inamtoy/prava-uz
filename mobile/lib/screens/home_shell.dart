import 'package:flutter/material.dart';

import '../settings.dart';
import '../theme.dart';
import '../updater.dart';
import '../widgets/update_dialog.dart';

import 'exam_start.dart';
import 'home.dart';
import 'leaderboard.dart';
import 'profile.dart';
import 'topics.dart';

/// Asosiy ekran: pastki menyu — Bosh, Biletlar, Imtihon, Reyting, Profil.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(vsync: this, duration: AppMotion.normal, value: 1);
  int _index = 0;
  // Har tab qayta ochilganda yangilanishi uchun kalit
  final _keys = [GlobalKey(), GlobalKey(), GlobalKey(), GlobalKey(), GlobalKey()];
  AppUpdate? _update; // "Keyinroq" bosilsa ham ekran pastida eslatma qoladi

  @override
  void initState() {
    super.initState();
    _checkUpdate();
  }

  Future<void> _checkUpdate() async {
    final update = await Updater.check();
    if (update == null || !mounted) return;
    setState(() => _update = update);
    await showUpdateDialog(context, update);
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  void _open(int i) {
    if (i == _index) return;
    setState(() {
      _index = i;
      _keys[i] = GlobalKey(); // tab ochilganda ma'lumot qayta yuklanadi
    });
    _fade.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(key: _keys[0], onOpenTab: _open),
      TopicsScreen(key: _keys[1]),
      ExamStartScreen(key: _keys[2]),
      LeaderboardScreen(key: _keys[3]),
      ProfileScreen(key: _keys[4]),
    ];
    final motion = AppSettings.motionOn(context);
    return Scaffold(
      // Tab almashganda yumshoq paydo bo'lish (250 ms, ease-out)
      body: AnimatedBuilder(
        animation: _fade,
        builder: (context, child) {
          final t = motion ? AppMotion.curve.transform(_fade.value) : 1.0;
          return Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 6 * (1 - t)), child: child));
        },
        child: IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_update != null) UpdateBar(update: _update!, onTap: () => showUpdateDialog(context, _update!)),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.line)),
              boxShadow: AppShadow.up,
            ),
            child: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _open,
              animationDuration: AppMotion.normal,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Bosh',
                ),
                NavigationDestination(
                  icon: Icon(Icons.style_outlined),
                  selectedIcon: Icon(Icons.style_rounded),
                  label: 'Biletlar',
                ),
                NavigationDestination(
                  icon: Icon(Icons.timer_outlined),
                  selectedIcon: Icon(Icons.timer_rounded),
                  label: 'Imtihon',
                ),
                NavigationDestination(
                  icon: Icon(Icons.emoji_events_outlined),
                  selectedIcon: Icon(Icons.emoji_events_rounded),
                  label: 'Reyting',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profil',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
