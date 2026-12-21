import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../settings.dart';
import '../theme.dart';
import '../widgets/ui.dart';

/// 3D avtodrom (`3dgame/`, `npm run build:mobile` → `assets/game/index.html`) — ilovaning o'zida,
/// to'liq ekranda, internetsiz. Tashqi brauzer ochilmaydi: faqat o'yin sahifasiga ruxsat.
///
/// O'yin → ilova (`AvtodromApp` kanali): `ready`, `exit`, `error:<sabab>`.
/// Ilova → o'yin: `window.avtodromApp.pause()`, `window.avtodromApp.back()`.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.hostFactory = WebGameHost.new, this.loadTimeout = const Duration(seconds: 20)});

  /// Testlarda WebView ishlamaydi — soxta host beriladi.
  final GameHostFactory hostFactory;
  final Duration loadTimeout;

  static const asset = 'assets/game/index.html';

  /// To'liq ekranda ochadi; yopilganda chaqirgan ekranga qaytadi.
  static Future<void> open(BuildContext context, {WidgetBuilder? builder}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: builder ?? (_) => const GameScreen(), fullscreenDialog: true));

  /// Ilova orientatsiyani cheklamaydi (manifest va Dart'da yo'q) — chiqishda hammasiga ruxsat qaytadi.
  static const appOrientations = <DeviceOrientation>[];
  static const gameOrientations = [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight];

  /// Faqat o'yinning o'z sahifasi (Android: file:///android_asset/flutter_assets/..., iOS: ilova ichidagi fayl).
  static bool isGameUrl(String url) {
    final u = Uri.tryParse(url);
    return u != null && u.scheme == 'file' && u.path.endsWith('/flutter_assets/$asset');
  }

  @override
  State<GameScreen> createState() => _GameScreenState();
}

typedef GameHostFactory = GameHost Function({required ValueChanged<String> onMessage, required VoidCallback onLoadError});

/// O'yin ko'rinishi (WebView) ustidan yupqa qatlam.
abstract class GameHost {
  Widget view();
  Future<void> load();
  Future<void> run(String js);
}

class WebGameHost implements GameHost {
  WebGameHost({required ValueChanged<String> onMessage, required VoidCallback onLoadError}) {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..enableZoom(false)
      ..setBackgroundColor(AppColors.splash)
      // O'yindagi console.log/xatolar — logcat'da "flutter" tegi bilan ([game] ...)
      ..setOnConsoleMessage((m) => debugPrint('[game] ${m.level.name}: ${m.message}'))
      ..addJavaScriptChannel('AvtodromApp', onMessageReceived: (m) => onMessage(m.message))
      ..setNavigationDelegate(
        NavigationDelegate(
          // Boshqa har qanday havola (http, intent, mailto ...) bloklanadi — tashqi brauzer ochilmaydi
          onNavigationRequest: (r) => GameScreen.isGameUrl(r.url) ? NavigationDecision.navigate : NavigationDecision.prevent,
          onWebResourceError: (e) {
            if (e.isForMainFrame ?? true) onLoadError();
          },
        ),
      );
    // Instruktor ovozi va motor tovushi: WebView ovozni qo'shimcha bosishsiz ham chiqara olsin
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) platform.setMediaPlaybackRequiresUserGesture(false);
    // Unumdorlikni kompyuterdan o'lchash uchun (chrome://inspect): faqat --dart-define=GAME_DEBUG=true bilan
    if (const bool.fromEnvironment('GAME_DEBUG')) AndroidWebViewController.enableDebugging(true);
  }

  late final WebViewController _controller;

  @override
  Widget view() {
    // Hamma barmoqlar darhol o'yinga (gesture arena'da kutmasdan) — gaz va rulni bir vaqtda bosish uchun
    final gestures = {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)};
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      // Hybrid composition: WebView Android'ning asl MotionEvent'ini oladi (TLHC'da telefonda ikkinchi barmoq yo'qolardi)
      return WebViewWidget.fromPlatformCreationParams(
        params: AndroidWebViewWidgetCreationParams(controller: platform, displayWithHybridComposition: true, gestureRecognizers: gestures),
      );
    }
    return WebViewWidget(controller: _controller, gestureRecognizers: gestures);
  }

  @override
  Future<void> load() => _controller.loadFlutterAsset(GameScreen.asset);

  @override
  Future<void> run(String js) => _controller.runJavaScript(js);
}

enum _Phase { loading, ready, failed }

class _GameScreenState extends State<GameScreen> {
  static const _channel = MethodChannel('uz.prava/updater');

  late final GameHost _host = widget.hostFactory(onMessage: _onMessage, onLoadError: () => _fail('load'));
  late final AppLifecycleListener _lifecycle;
  _Phase _phase = _Phase.loading;
  String _reason = 'load';
  Timer? _timeout;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _enterGameUi();
    _keepScreenOn(true);
    _lifecycle = AppLifecycleListener(
      // Telefon qo'ng'irog'i, Home tugmasi, ilovalar ro'yxati — o'yin pauza, ovoz va render to'xtaydi
      onInactive: _pause,
      onHide: _pause,
      onResume: _enterGameUi, // tizim panellari qaytib chiqqan bo'lishi mumkin
    );
    _load();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    try {
      _lifecycle.dispose();
    } finally {
      _restoreAppUi(); // xato bo'lsa ham orientatsiya, panellar va ekran holati tiklanadi
    }
    super.dispose();
  }

  void _load() {
    _timeout?.cancel();
    _timeout = Timer(widget.loadTimeout, () => _fail('timeout'));
    _safe(_host.load);
  }

  void _retry() {
    setState(() => _phase = _Phase.loading);
    _load();
  }

  void _onMessage(String msg) {
    if (!mounted) return;
    if (msg == 'ready') {
      _timeout?.cancel();
      setState(() => _phase = _Phase.ready);
    } else if (msg == 'exit') {
      _exit();
    } else if (msg.startsWith('error')) {
      _fail(msg.contains(':') ? msg.substring(msg.indexOf(':') + 1) : 'start');
    }
  }

  void _fail(String reason) {
    _timeout?.cancel();
    if (!mounted || _phase == _Phase.failed) return;
    setState(() {
      _phase = _Phase.failed;
      _reason = reason;
    });
  }

  void _pause() {
    if (_phase == _Phase.ready) _safe(() => _host.run('window.avtodromApp && window.avtodromApp.pause()'));
  }

  // Android "orqaga": haydash paytida — o'yinning pauza menyusi, menyu ochiq bo'lsa o'yin "exit" yuboradi
  void _onBack() {
    if (_phase == _Phase.ready) {
      _safe(() => _host.run('window.avtodromApp && window.avtodromApp.back()'));
    } else {
      _exit();
    }
  }

  void _exit() {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  static void _enterGameUi() {
    _safe(() => SystemChrome.setPreferredOrientations(GameScreen.gameOrientations));
    _safe(() => SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  }

  static void _restoreAppUi() {
    _safe(() => SystemChrome.setPreferredOrientations(GameScreen.appOrientations));
    // Flutter'ning boshlang'ich holati: ikkala panel ko'rinadi
    _safe(() => SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values));
    try {
      SystemChrome.setSystemUIOverlayStyle(statusBarStyle(dark: AppSettings.instance.resolveDark()));
    } catch (_) {}
    _keepScreenOn(false);
  }

  static void _keepScreenOn(bool on) => _safe(() => _channel.invokeMethod<void>('keepScreenOn', {'on': on}));

  /// Platforma chaqiruvi xatosi (iOS'da kanal yo'q, test muhiti) o'yinni to'xtatmaydi.
  static void _safe(Future<void> Function() f) {
    try {
      f().catchError((Object _) {});
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.signInk,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Notch va gesture panel tugmalarni yopmasin
            SafeArea(child: _host.view()),
            if (_phase == _Phase.loading) const _Loading(),
            if (_phase == _Phase.failed) _Failed(reason: _reason, onRetry: _retry, onExit: _exit),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.primary,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 36, height: 36, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.onPrimary)),
          const SizedBox(height: AppSpace.lg),
          Text('Maydon yuklanmoqda…', style: AppText.bodyLg.c(AppColors.onPrimary)),
        ],
      ),
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.reason, required this.onRetry, required this.onExit});
  final String reason;
  final VoidCallback onRetry;
  final VoidCallback onExit;

  ({String title, String message}) get _text => switch (reason) {
    'webgl' => (
      title: 'Telefon 3D grafikani qoʻllamaydi',
      message: 'Bu qurilmada WebGL ishlamayapti. Tizimdagi «Android System WebView»ni yangilab, qayta urinib koʻring.',
    ),
    'context' => (
      title: '3D grafika toʻxtab qoldi',
      message: 'Telefon xotirasi yetmagan boʻlishi mumkin. Boshqa ilovalarni yopib, qayta urinib koʻring.',
    ),
    'timeout' => (title: 'Maydon juda uzoq yuklanmoqda', message: 'Qayta urinib koʻring. Takrorlansa, ilovani qayta oching.'),
    _ => (title: 'Maydonni ochib boʻlmadi', message: 'Qayta urinib koʻring. Takrorlansa, ilovani qayta oching.'),
  };

  @override
  Widget build(BuildContext context) {
    final text = _text;
    return ColoredBox(
      color: AppColors.primary,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 40, color: AppColors.onPrimary),
                  const SizedBox(height: AppSpace.md),
                  Text(text.title, textAlign: TextAlign.center, style: AppText.h2.c(AppColors.onPrimary)),
                  const SizedBox(height: AppSpace.sm),
                  Text(text.message, textAlign: TextAlign.center, style: AppText.bodyMd.c(AppColors.onPrimaryMuted)),
                  const SizedBox(height: AppSpace.xl),
                  HeroButton(label: 'Qayta urinish', icon: Icons.refresh_rounded, onPressed: onRetry),
                  const SizedBox(height: AppSpace.sm),
                  TextButton(
                    onPressed: onExit,
                    style: TextButton.styleFrom(foregroundColor: AppColors.onPrimary, minimumSize: const Size(48, 48)),
                    child: Text('Chiqish', style: AppText.button.c(AppColors.onPrimary)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
