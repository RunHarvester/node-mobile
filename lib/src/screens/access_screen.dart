import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../config.dart';
import '../model.dart';
import '../rust/api.dart';
import '../theme/brand_tokens.dart';
import '../ui/app_icon.dart';
import '../ui/controls.dart';
import '../ui/kit.dart';

/// Access: who may send jobs through this phone, read-only; people are added and removed on the website (`access_tab.rs`).
class AccessScreen extends StatefulWidget {
  const AccessScreen({super.key});

  @override
  State<AccessScreen> createState() => _AccessScreenState();
}

class _AccessScreenState extends State<AccessScreen> {
  List<AccessView>? _entries;
  bool _failed = false;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_loaded) {
      _loaded = true;
      _load();
    }
  }

  Future<void> _load() async {
    final api = ModelScope.of(context).api;

    setState(() => _failed = false);

    try {
      final entries = await api.listAccess();

      if (mounted) setState(() => _entries = entries);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final t = BrandTokens.of(context);
    final model = ModelScope.of(context);
    final email = model.account?.email ?? s.accountUnknown;

    Widget message(String text, {Color? color, Widget? action}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: t.divider))),
      child: Row(
        children: [
          Expanded(child: Text(text, style: ts(color ?? t.text3, BrandTokens.textNote))),
          ?action,
        ],
      ),
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, tabBarInset(context) + 6),
      children: [
        Panel(
          title: s.accessTitle,
          note: s.accessNote,
          children: [
            PanelRow(
              first: true,
              leading: Avatar(_initial(email), fg: t.accent, bg: t.brandSoft),
              title: s.accessYou,
              hint: email,
              trailing: MonoBadge(s.accessOwner, fg: t.ok, bg: t.okBg, icon: Ic.shield),
            ),
            if (_failed)
              message(s.accessLoadFailed, color: t.err, action: FlatButton(label: s.actionRetryNow, small: true, onTap: _load))
            else if (_entries == null)
              message(s.accessLoading)
            else if (_entries!.isEmpty)
              message(s.accessEmpty)
            else
              for (final entry in _entries!)
                PanelRow(
                  leading: Avatar(_initial(entry.emailMasked ?? '${entry.userId}')),
                  title: entry.emailMasked ?? s.accessAccount(entry.userId),
                  hintWidget: Row(
                    children: [
                      Text(s.accessId(entry.userId), style: ts(t.text2, BrandTokens.textTechnical)),
                      const SizedBox(width: 8),
                      entry.active
                          ? MonoBadge(s.accessActive, fg: t.ok, bg: t.okBg)
                          : MonoBadge(s.accessPending, fg: t.warn, bg: t.warnBg),
                    ],
                  ),
                ),
          ],
        ),
        const SizedBox(height: 12),
        Text(s.accessManageHint, style: ts(t.text2, BrandTokens.textNote)),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FlatButton(label: s.accessManage, icon: Ic.external, onTap: () => model.api.openUrl('$siteUrl/nodes')),
        ),
      ],
    );
  }

  static String _initial(String text) => text.isEmpty ? '?' : text.substring(0, 1).toUpperCase();
}
