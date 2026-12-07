import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/brand_tokens.dart';
import 'app_icon.dart';
import 'motion.dart';

/// The UI typeface; `--dart-define=UI_FONT=Roboto` tries the phone's own font without touching the code.
const uiFont = String.fromEnvironment('UI_FONT', defaultValue: 'Manrope');

/// Text in the desktop's scale: 14 body, 13 note, 12 technical, 11 label (`theme.rs`).
TextStyle ts(Color color, double size, {FontWeight weight = FontWeight.w400, bool mono = false, double? height}) =>
    TextStyle(
      color: color,
      fontSize: size,
      fontWeight: weight,
      fontFamily: mono ? 'IBMPlexMono' : uiFont,
      height: height,
      decoration: TextDecoration.none,
    );

/// A flat press target: a 120 ms tint instead of a ripple. `builder` gets the press progress 0 → 1.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.builder, this.onTap, this.haptic = false, this.pressScale = 0});

  final Widget Function(BuildContext context, double pressed) builder;
  final VoidCallback? onTap;
  final bool haptic;

  /// How much the target shrinks while pressed (0.03 = 3 %): a tactile cue for buttons and cards.
  final double pressScale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _release() => Future<void>.delayed(const Duration(milliseconds: 70), () {
    if (mounted) setState(() => _down = false);
  });

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => _release() : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTap: enabled
          ? () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            }
          : null,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _down ? 1.0 : 0.0),
        duration: motionFast,
        curve: easeOut,
        builder: (context, t, _) => widget.pressScale == 0
            ? widget.builder(context, t)
            : Transform.scale(scale: 1 - widget.pressScale * t, child: widget.builder(context, t)),
      ),
    );
  }
}

/// Fades in and slides 4 px (220 ms) whenever [id] changes: state changes, tab switches, first-run steps.
class Entry extends StatelessWidget {
  const Entry({super.key, required this.id, required this.child});

  final Object id;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(id),
    tween: Tween(begin: 0, end: 1),
    duration: motionPanel,
    curve: easeOut,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, entryShift * (1 - t)), child: child),
    ),
    child: child,
  );
}

/// A number that glides to its target (480 ms), so a jump in speed reads as growth.
class AnimatedValue extends StatelessWidget {
  const AnimatedValue({super.key, required this.value, required this.builder});

  final double value;
  final Widget Function(BuildContext context, double value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value),
    duration: motionData,
    curve: easeOut,
    builder: (context, v, _) => builder(context, v),
  );
}

class FlatButton extends StatelessWidget {
  const FlatButton({
    super.key,
    required this.label,
    required this.onTap,
    this.primary = false,
    this.small = false,
    this.full = false,
    this.icon,
    this.height,
  });

  final String label;
  final VoidCallback? onTap;
  final bool primary, small, full;
  final String? icon;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Pressable(
      onTap: onTap,
      haptic: true,
      pressScale: 0.03,
      builder: (context, p) {
        final fg = primary ? t.onBrand : t.text;
        final radius = BorderRadius.circular(small ? 12 : 14);
        final decoration = primary
            ? BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color.lerp(t.brandHi, t.brandLo, p)!, Color.lerp(t.brandLo, t.brandActive, p)!],
                ),
                boxShadow: [BoxShadow(color: t.brand.withValues(alpha: 0.22), offset: const Offset(0, 4), blurRadius: 12)],
              )
            : BoxDecoration(
                borderRadius: radius,
                color: Color.lerp(t.raised, t.pressed, p),
                border: Border.all(color: t.borderStrong),
              );

        return Opacity(
          opacity: onTap == null ? 0.5 : 1,
          child: Container(
            height: height ?? (small ? 40 : 50),
            width: full ? double.infinity : null,
            padding: EdgeInsets.symmetric(horizontal: small ? 16 : 20),
            decoration: decoration,
            child: Row(
              mainAxisSize: full ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[AppIcon(icon!, size: small ? 16 : 18, color: fg), const SizedBox(width: 8)],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(fg, small ? BrandTokens.textBody : 15, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class IconTap extends StatelessWidget {
  const IconTap({super.key, required this.icon, required this.onTap, this.selected = false, this.label});

  final String icon;
  final VoidCallback onTap;
  final bool selected;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Semantics(
      label: label,
      button: true,
      child: Pressable(
        onTap: onTap,
        builder: (context, p) {
          final k = selected ? 1.0 : p;

          return Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Color.lerp(t.hover.withValues(alpha: 0), t.hover, k),
              shape: BoxShape.circle,
            ),
            child: Center(child: AppIcon(icon, size: 18, color: Color.lerp(t.text2, t.text, k)!)),
          );
        },
      ),
    );
  }
}

/// 50 × 30 with a 24 px knob: a thumb-sized switch (the desktop's is 36 × 20).
class Toggle extends StatelessWidget {
  const Toggle({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Semantics(
      toggled: value,
      child: Pressable(
        haptic: true,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        builder: (context, _) => AnimatedContainer(
          duration: motionState,
          curve: easeOut,
          width: 50,
          height: 30,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(color: value ? t.brand : t.track, borderRadius: BorderRadius.circular(15)),
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: t.knob,
              shape: BoxShape.circle,
              boxShadow: const [BoxShadow(color: Color(0x33000000), offset: Offset(0, 1), blurRadius: 3)],
            ),
          ),
        ),
      ),
    );
  }
}

/// `widgets::panel`: a bordered list with a header row (title, quiet note on the right).
class Panel extends StatelessWidget {
  const Panel({super.key, this.title, this.note, required this.children, this.padding});

  final String? title, note;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: t.cardGradient,
        borderRadius: BorderRadius.circular(BrandTokens.radiusCard),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.divider))),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 2,
                spacing: 8,
                children: [
                  Text(title!, style: ts(t.text, 17, weight: FontWeight.w800)),
                  if (note != null) Text(note!, style: ts(t.text2, BrandTokens.textTechnical)),
                ],
              ),
            ),
          if (padding != null) Padding(padding: padding!, child: Column(children: children)) else ...children,
        ],
      ),
    );
  }
}

/// A list row: a 32 px icon tile, a title with a hint, a trailing control; a divider above it.
class PanelRow extends StatelessWidget {
  const PanelRow({super.key, this.icon, this.leading, required this.title, this.hint, this.hintWidget, this.trailing, this.onTap, this.first = false});

  final String? icon;
  final Widget? leading;
  final String title;
  final String? hint;

  /// Replaces the hint text, e.g. an id with a status badge.
  final Widget? hintWidget;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Pressable(
      onTap: onTap,
      builder: (context, p) => Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: Color.lerp(t.sunken.withValues(alpha: 0), t.sunken, p),
          border: first ? null : Border(top: BorderSide(color: t.divider)),
        ),
        child: Row(
          children: [
            if (leading != null || icon != null) ...[leading ?? Tile(icon: icon!), const SizedBox(width: 14)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(t.text, 15, weight: FontWeight.w700)),
                  if (hintWidget != null)
                    Padding(padding: const EdgeInsets.only(top: 4), child: hintWidget)
                  else if (hint != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(hint!, style: ts(t.text2, BrandTokens.textTechnical, height: 1.35)),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

class Tile extends StatelessWidget {
  const Tile({super.key, required this.icon, this.size = 40, this.tint});

  final String icon;
  final double size;

  /// Gives the tile a soft tint of this colour (a state, a series); plain tiles stay neutral.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint == null ? t.sunken : tint!.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: tint == null ? t.border : tint!.withValues(alpha: 0.28)),
      ),
      child: Center(child: AppIcon(icon, size: size * 0.45, color: tint ?? t.text2)),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.text, {super.key, this.fg, this.bg, this.size = 44});

  final String text;
  final Color? fg, bg;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        gradient: bg == null
            ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [t.brandHi.withValues(alpha: 0.9), t.brandLo.withValues(alpha: 0.9)])
            : null,
      ),
      child: Center(
        child: Text(text, style: ts(fg ?? t.onBrand, size * 0.34, weight: FontWeight.w800)),
      ),
    );
  }
}

/// A technical chip: monospace, 4 px corners.
class MonoBadge extends StatelessWidget {
  const MonoBadge(this.text, {super.key, required this.fg, required this.bg, this.icon, this.border});

  final String text;
  final Color fg, bg;
  final String? icon;
  final Color? border;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(BrandTokens.radiusBadge),
      border: border == null ? null : Border.all(color: border!),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[AppIcon(icon!, size: 12, color: fg), const SizedBox(width: 4)],
        Text(text, style: ts(fg, BrandTokens.textTechnical, weight: FontWeight.w500, mono: true, height: 1.5)),
      ],
    ),
  );
}

/// A small, quiet section label.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: ts(BrandTokens.of(context).text2, BrandTokens.textLabel, weight: FontWeight.w600));
}

/// "Websites see   203.0.113.7 · HU": a 32 px row, label left, value right; a link row gets a › and a press tint.
class FactRow extends StatelessWidget {
  const FactRow({super.key, required this.label, this.value, this.valueWidget, this.valueColor, this.onTap, this.link = false});

  final String label;
  final String? value;
  final Widget? valueWidget;
  final Color? valueColor;
  final VoidCallback? onTap;
  final bool link;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Pressable(
      onTap: onTap,
      builder: (context, p) => SizedBox(
        height: 44,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The press tint reaches 6 px past the text, so the labels stay on the column's edge.
            Positioned(
              left: -10,
              right: -10,
              top: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color.lerp(t.hover.withValues(alpha: 0), t.hover, p),
                  borderRadius: BorderRadius.circular(BrandTokens.radiusControl),
                ),
              ),
            ),
            Row(
              children: [
                Text(label, style: ts(t.text2, BrandTokens.textBody)),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child:
                        valueWidget ??
                        Text(
                          value ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(valueColor ?? t.text, BrandTokens.textBody, weight: FontWeight.w600),
                        ),
                  ),
                ),
                if (link) ...[const SizedBox(width: 4), AppIcon(Ic.chevronRight, size: 12, color: t.text3)],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A thin progress bar whose fill glides to `fraction`.
class Meter extends StatelessWidget {
  const Meter({super.key, required this.fraction, required this.fill});

  final double fraction;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        width: double.infinity,
        child: AnimatedValue(
          value: fraction.clamp(0.0, 1.0),
          builder: (context, v) => Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: t.track)),
              FractionallySizedBox(widthFactor: v, heightFactor: 1, child: ColoredBox(color: fill)),
            ],
          ),
        ),
      ),
    );
  }
}

enum NoteTone { info, warn }

/// An info or warning note with an optional action.
class Note extends StatelessWidget {
  const Note({super.key, required this.text, this.tone = NoteTone.warn, this.actions = const []});

  final String text;
  final NoteTone tone;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);
    final fg = tone == NoteTone.warn ? t.warn : t.info;
    final bg = tone == NoteTone.warn ? t.warnBg : t.infoBg;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(BrandTokens.radiusCard), border: Border.all(color: fg.withValues(alpha: 0.2))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: AppIcon(tone == NoteTone.warn ? Ic.alert : Ic.info, color: fg),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: ts(fg, BrandTokens.textBody, height: 1.4)),
                if (actions.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Wrap(spacing: 16, children: actions)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A text link inside a note.
class NoteAction extends StatelessWidget {
  const NoteAction(this.label, this.onTap, {super.key, this.color});

  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    builder: (context, p) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(
        label,
        style: ts(color ?? BrandTokens.of(context).warn, BrandTokens.textNote, weight: FontWeight.w700).copyWith(
          decoration: p > 0.5 ? TextDecoration.underline : TextDecoration.none,
        ),
      ),
    ),
  );
}

/// A rounded gradient card: the building block of Home and Activity.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.radius = BrandTokens.radiusCard, this.glow});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// A soft light of this colour in the top-right corner (the hero card's state).
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: t.cardGradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: t.border),
      ),
      child: Stack(
        children: [
          if (glow != null)
            Positioned.fill(
              child: IgnorePointer(
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: glow),
                  duration: motionPanel,
                  builder: (context, c, _) => DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.95, -1.1),
                        radius: 1.1,
                        colors: [c!.withValues(alpha: 0.18), c.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// A square-ish stat: a small caption with an icon, a large number, a quiet unit under it.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.icon, required this.caption, required this.value, this.unit, this.tint, this.footer});

  final String icon, caption, value;
  final String? unit;
  final Color? tint;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(icon, size: 16, color: tint ?? t.text3),
              const SizedBox(width: 6),
              Flexible(child: Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(t.text2, BrandTokens.textTechnical, weight: FontWeight.w600))),
            ],
          ),
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(
              text: value,
              style: ts(t.text, 25, weight: FontWeight.w800, height: 1.1),
              children: [if (unit != null) TextSpan(text: ' $unit', style: ts(t.text3, BrandTokens.textNote, weight: FontWeight.w600))],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (footer != null) ...[const SizedBox(height: 8), footer!],
        ],
      ),
    );
  }
}
