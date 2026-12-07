import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../model.dart';
import '../theme/brand_tokens.dart';
import '../ui/app_icon.dart';
import '../ui/controls.dart';
import '../ui/kit.dart';
import 'access_screen.dart';
import 'activity_screen.dart';
import 'home_screen.dart';
import 'limits_screen.dart';

/// Home, Activity, Access, Limits. A floating pill bar over the content: the content runs under it and fades out in
/// a scrim, so nothing is cut by a hard line; the lists leave room for the bar at their end. The panel of a tab fades in and
/// slides 4 px, as it does on the desktop; a faint brand glow sits behind it in its own layer.
class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final model = ModelScope.of(context);
    final t = BrandTokens.of(context);
    final items = [
      NavItem(s.tabHome, Ic.smartphone),
      NavItem(s.tabActivity, Ic.activity),
      NavItem(s.tabAccess, Ic.users),
      NavItem(s.tabLimits, Ic.sliders),
    ];
    const pages = [HomeScreen(), ActivityScreen(), AccessScreen(), LimitsScreen()];
    // Back from a tab goes to Home first; from Home it leaves the app, as in other apps with a bottom bar.
    Widget back(Widget child) => PopScope(
      canPop: model.tabIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) model.selectTab(0);
      },
      child: child,
    );

    return back(
      Scaffold(
        backgroundColor: t.canvas,
        body: Stack(
          children: [
            const Positioned.fill(child: RepaintBoundary(child: _Glow())),
            SafeArea(
              bottom: false,
              child: Entry(id: model.tabIndex, child: pages[model.tabIndex]),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The content fades into the page colour just above the bar.
                  IgnorePointer(
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [t.canvas.withValues(alpha: 0), t.canvas],
                        ),
                      ),
                    ),
                  ),
                  ColoredBox(
                    color: t.canvas,
                    child: FlatTabBar(items: items, index: model.tabIndex, onSelect: model.selectTab),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow();

  @override
  Widget build(BuildContext context) {
    final t = BrandTokens.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.0, -1.15),
          radius: 0.95,
          colors: [t.brand.withValues(alpha: 0.12), t.brand.withValues(alpha: 0)],
        ),
      ),
    );
  }
}
