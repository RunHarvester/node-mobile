import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../config.dart';
import '../model.dart';
import '../theme/brand_tokens.dart';
import '../ui/app_icon.dart';
import '../ui/controls.dart';
import '../ui/kit.dart';
import '../ui/motion.dart';
import '../ui/route.dart';

/// The ⋮ menu (`overlays.rs`): toggles with a hint, links, the version, sign out.
Future<void> openMenu(BuildContext context, NodeModel model) => showMenuCard(
  context,
  builder: (menu) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final s = AppStrings.of(context);
      final t = BrandTokens.of(context);
      final autostart = model.settings?.autostart ?? false;

      Widget divider() => Container(height: 1, color: t.divider);

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MenuItem(
            icon: Ic.power,
            title: s.settingsAutostart,
            hint: s.settingsAutostartHint,
            trailing: Toggle(
              value: autostart,
              onChanged: (value) async {
                await model.api.setAutostart(value);
                await model.reloadSettings();
              },
            ),
            onTap: () async {
              await model.api.setAutostart(!autostart);
              await model.reloadSettings();
            },
          ),
          MenuItem(
            icon: Ic.bell,
            title: s.settingsNotifications,
            hint: model.notificationsAllowed ? s.settingsOn : s.settingsOff,
            onTap: () async {
              await model.api.openNotificationSettings();
              await model.refreshAndroid();
            },
          ),
          MenuItem(
            icon: Ic.battery,
            title: s.settingsBattery,
            hint: model.batteryExempt ? s.settingsAllowed : s.settingsRestricted,
            onTap: () async {
              await model.api.requestBatteryExemption(force: true);
              await model.refreshAndroid();
            },
          ),
          divider(),
          MenuItem(
            icon: Ic.external,
            title: s.menuOpenSite,
            onTap: () {
              Navigator.pop(menu);
              model.api.openUrl(siteUrl);
            },
          ),
          MenuItem(
            icon: Ic.info,
            title: s.menuVersion,
            trailing: FutureBuilder<String>(
              future: model.api.version(),
              builder: (context, snapshot) => Text(snapshot.data ?? '', style: ts(t.text2, BrandTokens.textTechnical, mono: true)),
            ),
            onTap: () {
              Navigator.pop(menu);
              showAbout(context, model);
            },
          ),
          divider(),
          MenuItem(
            icon: Ic.logout,
            title: s.menuSignOut,
            onTap: () async {
              Navigator.pop(menu);
              await confirmSignOut(context, model);
            },
          ),
        ],
      );
    },
  ),
);

Future<void> _showCard(BuildContext context, Widget Function(BuildContext) builder) {
  final t = BrandTokens.of(context);

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'dialog',
    barrierColor: t.canvas.withValues(alpha: 0.7),
    transitionDuration: motionPanel,
    pageBuilder: (context, _, _) => SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Container(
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
        child: Transform.translate(offset: Offset(0, entryShift * (1 - curved.value)), child: child),
      );
    },
  );
}

Future<void> showAbout(BuildContext context, NodeModel model) async {
  final version = await model.api.version();

  if (!context.mounted) return;

  await _showCard(context, (card) {
    final s = AppStrings.of(card);
    final t = BrandTokens.of(card);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const LogoTile(size: 40),
              const SizedBox(width: 12),
              Expanded(child: Text(s.appName, style: ts(t.text, BrandTokens.textSection, weight: FontWeight.w700))),
            ],
          ),
          const SizedBox(height: 12),
          Text(s.aboutText, style: ts(t.text2, BrandTokens.textNote, height: 1.45)),
          const SizedBox(height: 12),
          FactRow(label: s.aboutVersion, valueWidget: Text(version, style: ts(t.text, BrandTokens.textTechnical, mono: true))),
          FactRow(label: s.aboutPlatform, value: 'Android'),
          FactRow(label: s.aboutDeveloper, value: s.aboutDeveloperName),
          FactRow(label: s.aboutWebsite, value: Uri.parse(siteUrl).host, onTap: () => model.api.openUrl(siteUrl)),
          FactRow(label: s.aboutSupport, value: supportEmail),
          FactRow(label: s.aboutLicense, value: s.aboutLicenseName),
          const SizedBox(height: 8),
          Text(s.aboutCopyright, style: ts(t.text3, BrandTokens.textLabel)),
          const SizedBox(height: 16),
          FlatButton(label: s.aboutClose, small: true, full: true, onTap: () => Navigator.pop(card)),
        ],
      ),
    );
  });
}

Future<void> confirmSignOut(BuildContext context, NodeModel model) => _showCard(context, (card) {
  final s = AppStrings.of(card);
  final t = BrandTokens.of(card);

  return Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.signOutConfirm, style: ts(t.text, BrandTokens.textBody, height: 1.45)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: FlatButton(label: s.signInCancel, small: true, onTap: () => Navigator.pop(card))),
            const SizedBox(width: 8),
            Expanded(
              child: FlatButton(
                label: s.menuSignOut,
                small: true,
                primary: true,
                onTap: () {
                  Navigator.pop(card);
                  model.signOut();
                },
              ),
            ),
          ],
        ),
      ],
    ),
  );
});
