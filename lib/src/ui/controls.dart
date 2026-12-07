import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/brand_tokens.dart';
import 'app_icon.dart';
import 'kit.dart';
import 'motion.dart';

/// A slider over a fixed set of stops: a 4 px red track, a white knob, snapping with a short glide (`slider.rs`).
/// The value is saved when the finger lifts.
class StopSlider extends StatefulWidget {
  const StopSlider({super.key, required this.stops, required this.stop, required this.onChanged, this.onPreview});

  /// Number of stops, the last one being "no limit".
  final int stops;
  final int stop;
  final ValueChanged<int> onChanged;

  /// The stop under the finger while dragging, so the value label follows it before the release.
  final ValueChanged<int>? onPreview;

  @override
  State<StopSlider> createState() => _StopSliderState();
}

class _StopSliderState extends State<StopSlider> {
  double? _drag;

  int _at(double dx, double width) => ((dx / width) * (widget.stops - 1)).round().clamp(0, widget.stops - 1);

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final position = _drag ?? widget.stop / (widget.stops - 1);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (d) {
            setState(() => _drag = (d.localPosition.dx / width).clamp(0.0, 1.0));
            widget.onPreview?.call(_at(_drag! * width, width));
          },
          onHorizontalDragUpdate: (d) {
            final before = _at((_drag ?? 0) * width, width);

            setState(() => _drag = (d.localPosition.dx / width).clamp(0.0, 1.0));

            final now = _at(_drag! * width, width);

            if (now != before) {
              HapticFeedback.selectionClick();
              widget.onPreview?.call(now);
            }
          },
          onHorizontalDragEnd: (_) {
            final stop = _at(_drag! * width, width);

            setState(() => _drag = null);
            widget.onChanged(stop);
          },
          onTapUp: (d) {
            HapticFeedback.selectionClick();
            widget.onChanged(_at(d.localPosition.dx, width));
          },
          child: SizedBox(
            height: 40,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: position),
              duration: _drag == null ? motionState : Duration.zero,
              curve: easeOut,
              builder: (context, p, _) {
                const knob = 26.0;
                final x = knob / 2 + (width - knob) * p;

                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(height: 8, decoration: BoxDecoration(color: t.track, borderRadius: BorderRadius.circular(4))),
                    Container(
                      width: x,
                      height: 8,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [t.brandLo, t.brandHi]),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Positioned(
                      left: x - knob / 2,
                      child: Container(
                        width: knob,
                        height: knob,
                        decoration: BoxDecoration(
                          color: t.knob,
                          shape: BoxShape.circle,
                          border: Border.all(color: t.brand, width: 3),
                          boxShadow: const [BoxShadow(color: Color(0x40000000), offset: Offset(0, 2), blurRadius: 5)],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// The room a scrolling list leaves at its end for the floating bar.
double tabBarInset(BuildContext context) => MediaQuery.paddingOf(context).bottom + FlatTabBar.reserved;

/// A text field: a border that turns brand red on focus. 52 px high, like the buttons beside it.
class FlatField extends StatefulWidget {
  const FlatField({super.key, required this.controller, this.hint, this.onSubmitted, this.keyboardType, this.autofocus = false});

  final TextEditingController controller;
  final String? hint;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final bool autofocus;

  @override
  State<FlatField> createState() => _FlatFieldState();
}

class _FlatFieldState extends State<FlatField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return AnimatedContainer(
      duration: motionFast,
      curve: easeOut,
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: t.sunken,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _focus.hasFocus ? t.brand : t.borderStrong, width: _focus.hasFocus ? 2 : 1),
      ),
      alignment: Alignment.centerLeft,
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        autofocus: widget.autofocus,
        keyboardType: widget.keyboardType,
        onSubmitted: widget.onSubmitted,
        cursorColor: t.brand,
        style: ts(t.text, 15),
        decoration: InputDecoration.collapsed(hintText: widget.hint, hintStyle: ts(t.textOff, 15)),
      ),
    );
  }
}

class NavItem {
  const NavItem(this.label, this.icon);

  final String label, icon;
}

/// The bottom bar: a floating rounded pill; a soft highlight glides under the selected tab. It sits over the content
/// (see `Shell`), which fades out behind it, so nothing is cut by a hard line.
class FlatTabBar extends StatelessWidget {
  const FlatTabBar({super.key, required this.items, required this.index, required this.onSelect});

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  /// Height of the bar with its margins: the room the content leaves at its bottom.
  static const reserved = 92.0;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: SafeArea(
        top: false,
        child: Container(
          height: 66,
          decoration: BoxDecoration(
            gradient: t.cardGradient,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: t.border),
            boxShadow: [BoxShadow(color: t.shadow, offset: const Offset(0, 6), blurRadius: 18)],
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final slot = box.maxWidth / items.length;

              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: motionPanel,
                    curve: easeOut,
                    left: index * slot + 6,
                    top: 6,
                    width: slot - 12,
                    height: 54,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: t.brandSoft,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: t.brand.withValues(alpha: 0.25)),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: Pressable(
                            haptic: true,
                            onTap: () => onSelect(i),
                            builder: (context, p) => _NavButton(item: items[i], selected: i == index, pressed: p),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.selected, required this.pressed});

  final NavItem item;
  final bool selected;
  final double pressed;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: selected ? t.accent : t.text2),
      duration: motionState,
      curve: easeOut,
      builder: (context, colour, _) {
        final tint = Color.lerp(colour, t.text, pressed * 0.5)!;

        return SizedBox(
          height: 66,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(item.icon, size: 22, color: tint),
                const SizedBox(height: 4),
                Text(item.label, style: ts(tint, BrandTokens.textLabel, weight: selected ? FontWeight.w800 : FontWeight.w600)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One entry of the ⋮ menu.
class MenuItem extends StatelessWidget {
  const MenuItem({super.key, required this.icon, required this.title, this.hint, this.trailing, this.onTap, this.danger = false});

  final String icon, title;
  final String? hint;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return Pressable(
      onTap: onTap,
      builder: (context, p) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(minHeight: 44),
        color: Color.lerp(t.hover.withValues(alpha: 0), t.hover, p),
        child: Row(
          children: [
            AppIcon(icon, color: danger ? t.err : t.text2),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ts(danger ? t.err : t.text, BrandTokens.textBody)),
                  if (hint != null) Text(hint!, style: ts(t.text2, BrandTokens.textTechnical, height: 1.35)),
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

/// The ⋮ menu: an overlay card (radius 10, large shadow) that drops in under the top bar.
Future<void> showMenuCard(BuildContext context, {required Widget Function(BuildContext) builder}) {
  final t = BrandTokens.of(context);

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'menu',
    barrierColor: const Color(0x00000000),
    transitionDuration: motionFast,
    pageBuilder: (context, _, _) => SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.only(top: 64, right: 14, left: 14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: t.raised,
                borderRadius: BorderRadius.circular(BrandTokens.radiusOverlay),
                border: Border.all(color: t.border),
                boxShadow: [
                  BoxShadow(color: t.shadow, offset: const Offset(0, 14), blurRadius: 36),
                  BoxShadow(color: t.shadowSoft, offset: const Offset(0, 4), blurRadius: 10),
                ],
              ),
              child: Material(type: MaterialType.transparency, child: builder(context)),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: easeOut);

      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, -0.02), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}
