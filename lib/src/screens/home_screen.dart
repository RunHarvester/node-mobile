import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../limits_math.dart';
import '../model.dart';
import '../node_api.dart';
import '../status_view.dart';
import '../theme/brand_tokens.dart';
import '../ui/app_icon.dart';
import '../ui/controls.dart';
import '../ui/kit.dart';
import '../ui/route.dart';
import 'menu.dart';

/// Home: who is signed in, one hero card with the state, its action and the route, today's numbers as tiles, and the facts
/// an owner checks (`crates/rh-node-app/src/ui/left_pane.rs` has the same content in a narrow column).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _notificationsDismissed = false;
  bool _batteryDismissed = false;
  bool _editingName = false;
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _commitName(NodeModel model) async {
    if (!_editingName) return;

    setState(() => _editingName = false);

    final next = _name.text.trim();

    if (next.isEmpty || next == model.settings?.nodeName) return;

    try {
      await model.api.rename(next);
      await model.reloadSettings();
    } catch (_) {
      // The old name stays; the field closes either way.
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = ModelScope.of(context);

    // Stats arrive twice a second; only Home and Activity follow them, so the other tabs are never rebuilt for them.
    return ListenableBuilder(listenable: model.statsFeed, builder: (context, _) => _content(context, model));
  }

  Widget _content(BuildContext context, NodeModel model) {
    final s = AppStrings.of(context);
    final t = BrandTokens.of(context);
    final status = model.status;

    if (status == null) return const SizedBox.shrink();

    final view = statusView(s, status, enabled: model.enabled, now: DateTime.now());
    final stats = model.stats;
    final limits = model.settings?.limits;
    final since = model.onlineSince;
    final email = model.account?.email;
    final nodeName = model.settings?.nodeName ?? 'This phone';

    Future<void> act(StatusAction action) async => switch (action) {
      StatusAction.resumeNow => model.api.resume(),
      StatusAction.retryNow => model.retryNow(),
      StatusAction.signInAgain => model.signOut(),
      StatusAction.turnOn => model.turnOn(),
    };

    String exitText() {
      if (!view.live) return s.factNotSharing;

      final exit = model.exit;

      if (exit != null) return exit.country == null ? exit.ip : '${exit.ip} · ${exit.country}';

      return model.exitFailed ? s.factNotSharing : s.factChecking;
    }

    String lastConnection() {
      final at = stats?.lastSessionAt;

      if (at != null) {
        final time = DateTime.parse(at);
        final ago = DateTime.now().difference(time).inSeconds;
        final clock = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

        return ago < 3600 ? formatAgo(ago < 0 ? 0 : ago) : s.atClock(clock);
      }

      return (stats?.sessionsToday ?? 0) > 0 ? s.factNotSharing : s.factNoneToday;
    }

    final summary = limits == null ? null : limitsSummary(s, limits);
    final noLimits = summary == null || summary == s.limitsNone;
    final bytesToday = (stats?.bytesTodayDown ?? 0) + (stats?.bytesTodayUp ?? 0);
    final hour = DateTime.now().hour;
    final thisHour = (stats?.hourlyBytes.length ?? 0) > hour ? stats!.hourlyBytes[hour] : 0;
    final live = view.live;
    // Ambient motion only while data actually moves: an idle, connected phone draws nothing and costs no battery.
    final traffic = live && ((stats?.activeSessions ?? 0) > 0 || (stats?.speedDownBytesPerSec ?? 0) + (stats?.speedUpBytesPerSec ?? 0) > 0);
    final cap = limits?.dailyCapBytes;
    final showNotifications = model.enabled && !model.starting && !model.notificationsAllowed && !_notificationsDismissed;
    // One notice at a time: the battery one waits until the notification one is dealt with.
    final showBattery =
        model.enabled &&
        !model.starting &&
        !model.batteryExempt &&
        !_batteryDismissed &&
        (model.notificationsAllowed || _notificationsDismissed);
    final glow = switch (view.tone) {
      Tone.live => t.okSolid,
      Tone.warn => t.warn,
      Tone.err => t.err,
      Tone.idle => null,
    };
    final primaryAction = view.action;
    final showSwitch = view.switchEnabled && (view.switchOn || primaryAction == null);

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, tabBarInset(context) + 6),
      children: [
        Row(
          children: [
            const LogoTile(size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text(s.appName, style: ts(t.text, 17, weight: FontWeight.w800))),
            IconTap(icon: Ic.more, label: s.settingsTitle, onTap: () => openMenu(context, model)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Avatar(_initials(email ?? nodeName)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    email ?? s.accountUnknown,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(t.text, 16, weight: FontWeight.w700),
                  ),
                  if (_editingName)
                    Focus(
                      onFocusChange: (focused) {
                        if (!focused) _commitName(model);
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: FlatField(
                          controller: _name,
                          hint: s.nodeNamePlaceholder,
                          autofocus: true,
                          onSubmitted: (_) => _commitName(model),
                        ),
                      ),
                    )
                  else
                    Pressable(
                      onTap: () => setState(() {
                        _name.text = model.settings?.nodeName ?? '';
                        _editingName = true;
                      }),
                      builder: (context, p) {
                        final c = Color.lerp(t.text2, t.text, p)!;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon(Ic.smartphone, size: 14, color: c),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(nodeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(c, BrandTokens.textNote)),
                              ),
                              const SizedBox(width: 6),
                              Opacity(opacity: 0.5 + 0.5 * p, child: AppIcon(Ic.edit, size: 14, color: c)),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (model.appUpdate != AppUpdate.none) ...[
          Note(
            tone: NoteTone.info,
            text: switch (model.appUpdate) {
              AppUpdate.downloading => s.updateDownloading,
              AppUpdate.ready => s.updateReady,
              _ => s.updateAvailable,
            },
            actions: [
              if (model.appUpdate == AppUpdate.available)
                NoteAction(s.updateInstall, model.downloadUpdate, color: t.info)
              else if (model.appUpdate == AppUpdate.ready)
                NoteAction(s.updateRestart, model.api.installUpdate, color: t.info),
            ],
          ),
          const SizedBox(height: 8),
        ],
        if (showNotifications) ...[
          Note(
            text: s.hintNotificationsOff,
            actions: [
              NoteAction(s.hintOpenSettings, model.api.openNotificationSettings),
              NoteAction(s.hintDismiss, () => setState(() => _notificationsDismissed = true), color: t.text2),
            ],
          ),
          const SizedBox(height: 8),
        ],
        if (showBattery) ...[
          Note(
            text: s.hintBatteryOptimization,
            actions: [
              NoteAction(s.hintOpenSettings, () async {
                await model.api.requestBatteryExemption(force: true);
                await model.refreshAndroid();
              }),
              NoteAction(s.hintDismiss, () => setState(() => _batteryDismissed = true), color: t.text2),
            ],
          ),
          const SizedBox(height: 8),
        ],
        // The hero: the state in big type, the route that shows it, and one or two buttons. No power button, no switch.
        SurfaceCard(
          radius: BrandTokens.radiusHero,
          glow: glow,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Entry(
                id: view.title,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The dot sits on the first line of the title, which may wrap.
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Transform.translate(offset: const Offset(-6, 0), child: StatusDot(tone: view.tone, pulse: traffic, size: 12)),
                        ),
                        Flexible(child: Text(view.title, style: ts(t.text, 27, weight: FontWeight.w800, height: 1.15))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(view.reason, style: ts(t.text2, 15, height: 1.45)),
                  ],
                ),
              ),
              RouteStrip(tone: view.tone, spinning: view.motion == Motion.spin, traffic: traffic),
              if (primaryAction != null) ...[
                FlatButton(label: actionLabel(s, primaryAction), primary: true, full: true, onTap: () => act(primaryAction)),
                if (showSwitch) const SizedBox(height: 10),
              ],
              if (showSwitch)
                FlatButton(
                  label: view.switchOn ? s.actionTurnOff : s.actionTurnOn,
                  primary: !view.switchOn,
                  full: true,
                  onTap: model.toggle,
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatTile(
                  icon: Ic.activity,
                  caption: s.trafficSpeed,
                  tint: live ? t.chartDown : null,
                  value: formatMegabits(live ? stats?.speedDownBytesPerSec ?? 0 : 0),
                  unit: s.rateUnit,
                  footer: Text(
                    '↑ ${formatMegabits(live ? stats?.speedUpBytesPerSec ?? 0 : 0)}',
                    style: ts(t.text2, BrandTokens.textTechnical, weight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  icon: Ic.layers,
                  caption: s.trafficToday,
                  value: formatBytes(bytesToday),
                  footer: cap == null
                      ? Text(s.limitNone, style: ts(t.text3, BrandTokens.textTechnical, weight: FontWeight.w600))
                      : Meter(fraction: bytesToday / cap, fill: bytesToday >= cap ? t.errSolid : t.brand),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatTile(
                  icon: Ic.clock,
                  caption: s.trafficThisHour,
                  value: formatBytes(thisHour),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  icon: Ic.users,
                  caption: s.openSessions,
                  tint: live && (stats?.activeSessions ?? 0) > 0 ? t.okSolid : null,
                  value: '${live ? stats?.activeSessions ?? 0 : 0}',
                  footer: Text(s.sessionsTodayCount(stats?.sessionsToday ?? 0), style: ts(t.text3, BrandTokens.textTechnical, weight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
          child: Column(
            children: [
              FactRow(label: s.factExit, value: exitText()),
              FactRow(
                label: s.factSharingFor,
                value: live && since != null ? formatDuration(DateTime.now().difference(since).inSeconds) : s.factNotSharing,
              ),
              FactRow(label: s.factLastConnection, value: lastConnection()),
              FactRow(
                label: s.factLimits,
                value: noLimits ? s.limitsNotSet : summary,
                valueColor: noLimits ? t.warn : t.text,
                link: true,
                onTap: () => model.selectTab(3),
              ),
              FactRow(label: s.factAccess, value: s.modeOnlyMe, link: true, onTap: () => model.selectTab(2)),
              FactRow(
                label: s.creditsTitle,
                valueWidget: MonoBadge(s.soon, fg: t.text3, bg: t.surface.withValues(alpha: 0), border: t.borderStrong),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _initials(String text) {
    final parts = text.split(RegExp(r'[\s@._-]+')).where((p) => p.isNotEmpty).toList();

    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length.clamp(1, 2)).toUpperCase();

    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}
