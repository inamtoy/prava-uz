import 'package:flutter/material.dart';

import '../api.dart';
import 'road_art.dart';
import '../settings.dart';
import '../theme.dart';

// =====================================================================
//  Qayta ishlatiladigan UI komponentlari (faqat theme.dart tokenlari bilan)
// =====================================================================

enum ButtonKind { primary, secondary, text }

/// Tugma: primary / secondary / text. Holatlar: default, pressed (kichrayish + overlay),
/// disabled (`onPressed: null`), loading (spinner, bosilmaydi, rang saqlanadi).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = ButtonKind.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.danger = false,
    this.iconAfter = false,
  });

  final String label;
  /// Ikon matndan keyin (masalan "Keyingi →").
  final bool iconAfter;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final IconData? icon;
  final bool loading;
  final bool expand;

  /// Xavfli harakat (chiqish) — matn/chegara qizil.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = switch (kind) {
      ButtonKind.primary => AppColors.onPrimary,
      _ => danger ? AppColors.danger : (kind == ButtonKind.text ? AppColors.primaryText : AppColors.ink),
    };
    final content = AnimatedSwitcher(
      duration: AppMotion.fast,
      child: loading
          ? SizedBox(
              key: const ValueKey('l'),
              width: AppIcon.sm,
              height: AppIcon.sm,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
            )
          : Row(
              key: const ValueKey('c'),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null && !iconAfter) ...[Icon(icon, size: AppIcon.sm), const SizedBox(width: AppSpace.sm)],
                Flexible(child: Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis)),
                if (icon != null && iconAfter) ...[const SizedBox(width: AppSpace.sm), Icon(icon, size: AppIcon.sm)],
              ],
            ),
    );
    final press = loading ? () {} : onPressed;
    final Widget button = switch (kind) {
      ButtonKind.primary => FilledButton(onPressed: press, child: content),
      ButtonKind.secondary => OutlinedButton(
        onPressed: press,
        style: danger
            ? OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: BorderSide(color: AppColors.danger.withValues(alpha: .5)))
            : null,
        child: content,
      ),
      ButtonKind.text => TextButton(
        onPressed: press,
        style: danger ? TextButton.styleFrom(foregroundColor: AppColors.danger) : null,
        child: content,
      ),
    };
    return Pressable(
      enabled: onPressed != null && !loading,
      child: expand && kind != ButtonKind.text ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

/// Bosilganda yumshoq kichrayadi (pressed holat).
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.enabled = true, this.scale = .97});
  final Widget child;
  final bool enabled;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.enabled && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down && AppSettings.motionOn(context) ? widget.scale : 1,
      duration: const Duration(milliseconds: 120),
      curve: AppMotion.curve,
      child: widget.child,
    ),
  );
}

/// Karta: oq sirt, radius 20, chegarasiz (fon bilan ajraladi). `onTap` bo'lsa — bosiladigan.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpace.cardPad),
    this.color,
    this.borderColor,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  /// Faqat holatni ta'kidlash uchun (masalan tanlangan karta); sukut bo'yicha chegara yo'q.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final card = Material(
      color: color ?? AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.rCard,
        side: borderColor == null ? BorderSide.none : BorderSide(color: borderColor!),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
    return onTap == null ? card : Pressable(scale: .985, child: card);
  }
}

/// Bo'lim sarlavhasi (namunadagi `.section`: 16 px, qalin, chetdan 4 px) + ixtiyoriy "Hammasi (60)" havolasi.
/// `top` — oldingi blokdan ajratuvchi bo'shliq (ro'yxat ichida bo'lim boshlanganda).
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction, this.top = 0});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(AppSpace.xs, top, AppSpace.xs, AppSpace.md),
    child: Row(
      children: [
        Expanded(child: Semantics(header: true, child: Text(title, style: AppText.h3))),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm), textStyle: AppText.label),
            child: Text(action!),
          ),
      ],
    ),
  );
}

/// Sahifa sarlavhasi + izoh (namunadagi `.title` 22 px va `.muted` 13 px) — AppBar'siz tab ekranlari uchun.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: Text(title, style: AppText.h1)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: AppText.sub),
            ],
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: AppSpace.md), trailing!],
    ],
  );
}

/// Ekran ro'yxati: ekran chetlari, kartalar orasida `gap`, elementlar yumshoq paydo bo'ladi.
class ScreenList extends StatelessWidget {
  const ScreenList({super.key, required this.children, this.padding, this.animate = true});
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;
  final bool animate;

  @override
  Widget build(BuildContext context) => ListView(
    padding: padding ?? const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.sm, AppSpace.screen, AppSpace.xl),
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(height: AppSpace.gap),
        animate ? Appear(delay: Duration(milliseconds: 30 * i.clamp(0, 8)), child: children[i]) : children[i],
      ],
    ],
  );
}

/// Yumshoq fonli kvadrat ichida ikon (vizual belgi).
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, required this.color, required this.background, this.size = 40});
  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: background, borderRadius: AppRadius.rMd),
    child: Icon(icon, color: color, size: size * .55),
  );
}

/// Ko'rsatkich kartasi: qiymat katta va qora, label kichik va kulrang.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label, required this.icon, required this.color, required this.background});
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(AppSpace.md),
    child: Row(
      children: [
        IconTile(icon: icon, color: color, background: background),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: AppText.numMd)),
              Text(label, style: AppText.caption.c(AppColors.ink3), maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Kichik belgi (pill): "Siz", "18/20", "Yangi".
class AppBadge extends StatelessWidget {
  const AppBadge(this.text, {super.key, required this.color, this.background, this.icon, this.solid = false});
  final String text;
  final Color color;
  final Color? background;
  final IconData? icon;
  final bool solid;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: 3),
    decoration: BoxDecoration(
      color: solid ? color : (background ?? color.withValues(alpha: .12)),
      borderRadius: AppRadius.rFull,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 14, color: solid ? AppColors.onPrimary : color), const SizedBox(width: AppSpace.xs)],
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: solid ? AppColors.onPrimary : color),
          ),
        ),
      ],
    ),
  );
}

/// Filtr chipi: label + son ("Boshlanmagan 42").
class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.label, required this.selected, required this.onTap, this.count});
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    selected: selected,
    onSelected: (_) => onTap(),
    side: BorderSide(color: selected ? AppColors.primary : AppColors.line),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    label: Text.rich(
      TextSpan(
        children: [
          TextSpan(text: label),
          if (count != null)
            TextSpan(
              text: '  $count',
              style: TextStyle(color: selected ? AppColors.primaryText : AppColors.ink3, fontWeight: FontWeight.w500),
            ),
        ],
      ),
      style: AppText.label.c(selected ? AppColors.primaryText : AppColors.ink2),
    ),
  );
}

/// Yumaloq progress chizig'i, qiymat o'zgarganda silliq to'ladi.
/// Qiymat 0 bo'lsa to'ldirilgan qism umuman chizilmaydi (faqat bo'sh yo'lak).
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({super.key, required this.value, this.color, this.track, this.height = 8});
  final double value;
  final Color? color;
  final Color? track;
  final double height;

  @override
  Widget build(BuildContext context) {
    final target = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Semantics(
      value: '${(target * 100).round()}%',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: target),
        duration: AppSettings.motionOn(context) ? const Duration(milliseconds: 700) : Duration.zero,
        curve: AppMotion.curve,
        builder: (context, v, _) => SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(painter: _BarPainter(v, color ?? AppColors.primary, track ?? AppColors.track)),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.value, this.color, this.track);
  final double value;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = track);
    if (value <= 0) return;
    final w = size.width * value;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, size.height), r), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.value != value || old.color != color || old.track != track;
}

/// Hero panel (namunadagi `.hero`): ko'k fon, radius 24, o'ngda yo'l rasmi. Ekrandagi asosiy blok.
/// `road: false` — yo'lsiz (matn butun kenglikda).
class HeroPanel extends StatelessWidget {
  const HeroPanel({super.key, required this.child, this.road = true, this.padding = const EdgeInsets.all(20)});
  final Widget child;
  final bool road;
  final EdgeInsetsGeometry padding;

  /// Hero ichidagi matn uslublari.
  static TextStyle get sub => AppText.sub.c(AppColors.onPrimaryMuted);
  static TextStyle get title => AppText.h1.copyWith(fontSize: 26, color: AppColors.onPrimary);
  static TextStyle get number => AppText.hero.c(AppColors.onPrimary);

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: AppRadius.rHero,
    child: ColoredBox(
      color: AppColors.primary,
      child: Stack(
        children: [
          // Yo'l hero balandligi bo'yicha cho'ziladi (katta shriftda ham pastgacha yetadi)
          if (road) const Positioned(right: 0, top: 0, bottom: 0, child: HeroRoad()),
          Padding(padding: padding, child: child),
        ],
      ),
    ),
  );
}

/// Hero ichidagi oq tugma (ko'k fonda): balandligi kamida 50, matn kerak bo'lsa ikki qatorga o'tadi.
class HeroButton extends StatelessWidget {
  const HeroButton({super.key, required this.label, required this.onPressed, this.loading = false, this.icon});
  final String label;
  final bool loading;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    enabled: !loading && onPressed != null,
    child: SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: loading ? () {} : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.signWhite,
          foregroundColor: AppColors.onHeroButton,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.rButton),
        ),
        child: loading
            ? const SizedBox(
                width: AppIcon.sm,
                height: AppIcon.sm,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.onHeroButton),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: AppIcon.sm, color: AppColors.onHeroButton), const SizedBox(width: AppSpace.sm)],
                  Flexible(child: Text(label, textAlign: TextAlign.center, style: AppText.button.c(AppColors.onHeroButton))),
                ],
              ),
      ),
    ),
  );
}

/// Katta raqam + izoh (hero ichida yoki kartada): "20 / savol", "25 / daqiqa".
class FigureTile extends StatelessWidget {
  const FigureTile({super.key, required this.value, required this.label, this.onHero = false, this.color});
  final String value;
  final String label;
  final bool onHero;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: AppSpace.md),
    decoration: BoxDecoration(
      color: onHero ? AppColors.onPrimaryTile : AppColors.surface2,
      borderRadius: AppRadius.rButton,
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: AppText.numLg.c(color ?? (onHero ? AppColors.onPrimary : AppColors.ink))),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: AppText.caption.c(onHero ? AppColors.onPrimaryMuted : AppColors.ink3),
        ),
      ],
    ),
  );
}

/// Bir qator [FigureTile]: teng kenglik va teng balandlik (izoh ikki qatorga tushsa ham).
class FigureRow extends StatelessWidget {
  const FigureRow({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(width: AppSpace.sm),
        Expanded(child: children[i]),
      ],
    ]),
  );
}

/// Ixcham harakat kartasi: ikon, sarlavha, izoh, strelka. Balandligi kamida 56.
class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.icon,
    required this.color,
    required this.background,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
  });
  final IconData icon;
  final Color color, background;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.cardPad, vertical: AppSpace.md),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        children: [
          IconTile(icon: icon, color: color, background: background, size: 40),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.bodyMd.w(FontWeight.w500)),
                if (subtitle != null) Text(subtitle!, style: AppText.sub),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: AppSpace.sm), trailing!]
          else if (onTap != null) Icon(Icons.chevron_right_outlined, color: AppColors.ink3),
        ],
      ),
    ),
  );
}

/// Ro'yxat guruhi (namunadagi `.card.list`): bitta karta ichida qatorlar, orasida nozik chiziq.
class ListGroup extends StatelessWidget {
  const ListGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
    child: Column(children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const Divider(indent: AppSpace.cardPad, endIndent: AppSpace.cardPad),
        children[i],
      ],
    ]),
  );
}

/// Ro'yxat qatori (`.item`): ikon, nom, o'ngda qiymat/strelka. Balandligi kamida 52, matn kerak bo'lsa o'raladi.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.label,
    this.icon,
    this.leading,
    this.subtitle,
    this.value,
    this.onTap,
    this.trailing,
    this.labelStyle,
  });
  final IconData? icon;
  /// Ikon o'rniga ixtiyoriy widget (avatar, raqam).
  final Widget? leading;
  final String label;
  final String? subtitle;
  final String? value;
  final VoidCallback? onTap;
  final Widget? trailing;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.cardPad, vertical: AppSpace.sm),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: AppSpace.md)]
            else if (icon != null) ...[Icon(icon, size: AppIcon.sm, color: AppColors.ink3), const SizedBox(width: AppSpace.md)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: labelStyle ?? AppText.bodyMd),
                  if (subtitle != null) Text(subtitle!, style: AppText.caption.c(AppColors.ink3)),
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: AppSpace.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(value!, textAlign: TextAlign.end, style: AppText.sub),
              ),
            ],
            if (trailing != null) ...[const SizedBox(width: AppSpace.sm), trailing!]
            else if (onTap != null) ...[
              const SizedBox(width: AppSpace.xs),
              Icon(Icons.chevron_right_outlined, size: AppIcon.sm, color: AppColors.ink3),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Kalitli qator: butun qator bosiladi (48+ px), kalit holati ekran o'quvchiga aytiladi.
class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.icon, required this.label, required this.value, required this.onChanged});
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: () => onChanged(!value),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpace.cardPad, right: AppSpace.sm),
          child: Row(
            children: [
              Icon(icon, size: AppIcon.sm, color: AppColors.ink3),
              const SizedBox(width: AppSpace.md),
              Expanded(child: Text(label, style: AppText.bodyMd)),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Holat belgisi: rang + ikon (faqat rangga tayanmaydi). To'g'ri / xato / kutilmoqda.
enum Verdict { ok, bad, neutral }

class VerdictIcon extends StatelessWidget {
  const VerdictIcon(this.verdict, {super.key, this.size = AppIcon.sm});
  final Verdict verdict;
  final double size;

  @override
  Widget build(BuildContext context) => switch (verdict) {
    Verdict.ok => Icon(Icons.check_circle_rounded, size: size, color: AppColors.success, semanticLabel: 'toʻgʻri'),
    Verdict.bad => Icon(Icons.cancel_rounded, size: size, color: AppColors.danger, semanticLabel: 'xato'),
    Verdict.neutral => Icon(Icons.radio_button_unchecked_rounded, size: size, color: AppColors.ink4),
  };
}

/// Ism bosh harfi bilan avatar.
/// `filled` — to'q ko'k fon, oq harf (sozlamalardagi profil kartasi).
/// Harf o'lchami doira bilan birga o'sadi, lekin tizim shrift kattaligi uni doiradan chiqarib yubormaydi.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, required this.name, this.size = 56, this.filled = false});
  final String name;
  final double size;
  final bool filled;

  static String initialOf(String name) => name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(color: filled ? AppColors.primary : AppColors.primarySoft, shape: BoxShape.circle),
      child: Center(
        child: MediaQuery.withNoTextScaling(
          child: Text(
            initialOf(name),
            style: AppText.numMd.copyWith(fontSize: size * .5, height: 1, color: filled ? AppColors.onPrimary : AppColors.onPrimarySoft),
          ),
        ),
      ),
    ),
  );
}

/// Ekran pastidagi yopishqoq harakat paneli (thumb zone): chegara + yumshoq soya + safe area.
class StickyActionBar extends StatelessWidget {
  const StickyActionBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.line)),
      boxShadow: AppShadow.up,
    ),
    padding: EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.md, AppSpace.screen, AppSpace.md + MediaQuery.of(context).padding.bottom),
    child: child,
  );
}

/// Bo'sh holat: foydani aytadigan sarlavha, ikon, 1–2 maslahat va CTA.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.tips = const [],
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });
  final IconData icon;
  final String title;
  final String? message;
  final List<String> tips;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Karta ichida (to'liq ekran emas).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 56 : 72,
          height: compact ? 56 : 72,
          decoration: BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
          child: Icon(icon, size: compact ? 28 : 36, color: AppColors.primaryText),
        ),
        const SizedBox(height: AppSpace.lg),
        Text(title, style: AppText.h3, textAlign: TextAlign.center),
        if (message != null) ...[
          const SizedBox(height: AppSpace.xs),
          Text(message!, style: AppText.bodySm.c(AppColors.ink3), textAlign: TextAlign.center),
        ],
        if (tips.isNotEmpty) ...[
          const SizedBox(height: AppSpace.md),
          for (final t in tips)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: AppIcon.xs, color: AppColors.success),
                  const SizedBox(width: AppSpace.sm),
                  Flexible(child: Text(t, style: AppText.bodySm.c(AppColors.ink2))),
                ],
              ),
            ),
        ],
        if (actionLabel != null) ...[
          const SizedBox(height: AppSpace.lg),
          AppButton(label: actionLabel!, onPressed: onAction, expand: false),
        ],
      ],
    );
    if (compact) return AppCard(padding: const EdgeInsets.all(AppSpace.xl), child: Center(child: body));
    return Center(child: SingleChildScrollView(padding: const EdgeInsets.all(AppSpace.xl), child: body));
  }
}

/// Xato holati: do'stona xabar + "Qayta urinish".
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, required this.onRetry});
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = error is ApiException && (error as ApiException).status == 0;
    return EmptyState(
      icon: offline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      title: offline ? 'Internet aloqasi yoʻq' : 'Nimadir notoʻgʻri ketdi',
      message: offline ? 'Ulanishni tekshirib, qayta urinib koʻring.' : (error?.toString() ?? 'Birozdan keyin qayta urinib koʻring.'),
      actionLabel: 'Qayta urinish',
      onAction: onRetry,
    );
  }
}

/// Yuklanish skeleti: yumshoq "nafas oluvchi" blok.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = AppRadius.sm});
  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppSettings.motionOn(context) && !_c.isAnimating) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween(begin: 1.0, end: .45).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
    child: Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(widget.radius)),
    ),
  );
}

/// Ekran skeleti: sarlavha + bir nechta karta yoki katakchalar to'ri.
class SkeletonPage extends StatelessWidget {
  const SkeletonPage({super.key, this.cards = 3, this.grid = false, this.hero = true});
  final int cards;
  final bool grid;
  final bool hero;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: AppSpace.screenPadding,
    children: [
      if (hero) ...[
        const Skeleton(width: 180, height: 24),
        const SizedBox(height: AppSpace.lg),
        const Skeleton(height: 132, radius: AppRadius.md),
        const SizedBox(height: AppSpace.lg),
      ],
      if (grid)
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [for (var i = 0; i < 16; i++) const Skeleton(width: 76, height: 84, radius: AppRadius.md)],
        )
      else
        for (var i = 0; i < cards; i++) ...[
          AppCard(
            child: Row(
              children: [
                const Skeleton(width: 40, height: 40, radius: AppRadius.md),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [Skeleton(width: 140, height: 14), SizedBox(height: AppSpace.sm), Skeleton(height: 12)],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.md),
        ],
    ],
  );
}

/// Bolasini yumshoq ko'tarilib paydo qiladi (200–300 ms).
class Appear extends StatelessWidget {
  const Appear({super.key, required this.child, this.delay = Duration.zero});
  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) => !AppSettings.motionOn(context)
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: AppMotion.slow + delay,
          curve: Interval(delay.inMilliseconds / (AppMotion.slow + delay).inMilliseconds, 1, curve: AppMotion.curve),
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(offset: Offset(0, 8 * (1 - t)), child: child),
          ),
          child: child,
        );
}

/// Bottom sheet (tokenlar bilan): sarlavha, ixtiyoriy izoh va kontent.
Future<T?> showAppSheet<T>(BuildContext context, {required String title, String? message, required WidgetBuilder builder}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(AppSpace.xl, 0, AppSpace.xl, AppSpace.xl + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: AppText.h2),
              if (message != null) ...[
                const SizedBox(height: AppSpace.xs),
                Text(message, style: AppText.bodyMd.c(AppColors.ink3)),
              ],
              const SizedBox(height: AppSpace.xl),
              builder(ctx),
            ],
          ),
        ),
      ),
    );

/// Tasdiqlash oynasi (bottom sheet): asosiy va bekor qilish tugmalari. `true` — tasdiqlandi.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  String? message,
  Widget? content,
  required String confirmLabel,
  String cancelLabel = 'Bekor qilish',
  bool destructive = false,
}) async {
  final ok = await showAppSheet<bool>(
    context,
    title: title,
    message: message,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (content != null) ...[content, const SizedBox(height: AppSpace.xl)],
        destructive
            ? AppButton(label: confirmLabel, kind: ButtonKind.secondary, danger: true, onPressed: () => Navigator.pop(ctx, true))
            : AppButton(label: confirmLabel, onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: AppSpace.sm),
        AppButton(label: cancelLabel, kind: ButtonKind.text, onPressed: () => Navigator.pop(ctx, false)),
      ],
    ),
  );
  return ok == true;
}

/// Parol maydoni: ko'rsatish/yashirish tugmasi bilan.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.errorText,
    this.helperText,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
  });
  final TextEditingController controller;
  final String label;
  final String? errorText;
  final String? helperText;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    obscureText: _hidden,
    autocorrect: false,
    enableSuggestions: false,
    autofillHints: widget.autofillHints,
    textInputAction: widget.textInputAction,
    onSubmitted: widget.onSubmitted,
    decoration: InputDecoration(
      labelText: widget.label,
      errorText: widget.errorText,
      helperText: widget.helperText,
      prefixIcon: const Icon(Icons.lock_outline_rounded),
      suffixIcon: IconButton(
        tooltip: _hidden ? 'Parolni koʻrsatish' : 'Parolni yashirish',
        icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    ),
  );
}

/// Forma ostidagi xato xabari (yumshoq qizil fon + ikon).
class FormErrorBanner extends StatelessWidget {
  const FormErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Appear(
    child: Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(color: AppColors.dangerSoft, borderRadius: AppRadius.rMd),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.error_outline_rounded, color: AppColors.danger, size: AppIcon.sm),
        const SizedBox(width: AppSpace.sm),
        Expanded(child: Text(message, style: AppText.bodySm.c(AppColors.ink))),
      ]),
    ),
  );
}
