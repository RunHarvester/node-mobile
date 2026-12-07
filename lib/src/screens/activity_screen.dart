import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../config.dart';
import '../model.dart';
import '../theme/brand_tokens.dart';
import '../ui/app_icon.dart';
import '../ui/charts.dart';
import '../ui/controls.dart' show tabBarInset;
import '../ui/kit.dart';

/// Activity: both speeds in big numbers over the live chart, today's figures and traffic per hour. Volumes only, never sites.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = ModelScope.of(context);

    return ListenableBuilder(listenable: model.statsFeed, builder: (context, _) => _content(context, model));
  }

  Widget _content(BuildContext context, NodeModel model) {
    final s = AppStrings.of(context);
    final t = BrandTokens.of(context);
    final stats = model.stats;
    final live = model.status != null && model.enabled && model.liveDown.isNotEmpty;
    final cap = model.settings?.limits.dailyCapBytes;
    final today = (stats?.bytesTodayUp ?? 0) + (stats?.bytesTodayDown ?? 0);
    final hourly = [for (final v in stats?.hourlyBytes ?? List.filled(24, 0)) v];
    final hasHourly = hourly.any((bytes) => bytes > 0);
    // The chart never zooms in below 1 Mbit/s, so idle noise stays flat.
    final peak = [...model.liveDown, ...model.liveUp].fold<int>(125000, (a, b) => a > b ? a : b);
    final hasTraffic = [...model.liveDown, ...model.liveUp].any((v) => v > 0);

    Widget speed(Color color, String caption, int bytes) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(caption, style: ts(t.text2, BrandTokens.textNote, weight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          AnimatedValue(
            value: bytes.toDouble(),
            builder: (context, v) => Text.rich(
              TextSpan(
                text: formatMegabits(v.round()),
                style: ts(t.text, 34, weight: FontWeight.w800, height: 1.15),
                children: [TextSpan(text: ' ${s.rateUnit}', style: ts(t.text3, BrandTokens.textNote, weight: FontWeight.w600))],
              ),
            ),
          ),
        ],
      ),
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, tabBarInset(context) + 6),
      children: [
        SurfaceCard(
          radius: BrandTokens.radiusHero,
          glow: live ? t.chartDown : null,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  speed(t.chartDown, s.download, live ? stats?.speedDownBytesPerSec ?? 0 : 0),
                  speed(t.chartUp, s.upload, live ? stats?.speedUpBytesPerSec ?? 0 : 0),
                ],
              ),
              const SizedBox(height: 14),
              Stack(
                children: [
                  LiveChart(down: model.liveDown, up: model.liveUp, top: peak, downColor: t.chartDown, upColor: t.chartUp, gridColor: t.divider),
                  Positioned(
                    left: 0,
                    top: 0,
                    child: Text(s.chartScale(formatMegabits(peak)), style: ts(t.text3, BrandTokens.textLabel, weight: FontWeight.w600)),
                  ),
                  if (!hasTraffic)
                    Positioned.fill(
                      child: Center(child: Text(s.noTraffic, style: ts(t.text3, BrandTokens.textNote))),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(s.chartStart, style: ts(t.text3, BrandTokens.textLabel)),
                  Text(s.chartEnd, style: ts(t.text3, BrandTokens.textLabel)),
                ],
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
                  icon: Ic.layers,
                  caption: s.today,
                  value: formatBytes(today),
                  footer: cap == null
                      ? Text(s.limitNone, style: ts(t.text3, BrandTokens.textTechnical, weight: FontWeight.w600))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Meter(fraction: today / cap, fill: today >= cap ? t.errSolid : t.brand),
                            const SizedBox(height: 6),
                            Text(formatBytes(cap), style: ts(t.text3, BrandTokens.textTechnical, weight: FontWeight.w600)),
                          ],
                        ),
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
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.hourlyTitle, style: ts(t.text, 17, weight: FontWeight.w800)),
              if (hasHourly) ...[
                const SizedBox(height: 2),
                Text(s.hourlyMax(formatBytes(hourly.reduce((a, b) => a > b ? a : b))), style: ts(t.text2, BrandTokens.textTechnical)),
              ],
              const SizedBox(height: 12),
              if (hasHourly) ...[
                HourBars(hourly: hourly, barColor: t.chartDown, trackColor: t.border, currentHour: DateTime.now().hour),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [for (final tick in ['00', '06', '12', '18', '24']) Text(tick, style: ts(t.text3, BrandTokens.textLabel, weight: FontWeight.w600))],
                ),
              ] else ...[
                Text(s.hourlyEmpty, style: ts(t.text, 15, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(s.hourlyEmptyHint, style: ts(t.text2, BrandTokens.textNote, height: 1.4)),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FlatButton(label: s.openProxyProfiles, small: true, icon: Ic.external, onTap: () => model.api.openUrl(siteUrl)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
