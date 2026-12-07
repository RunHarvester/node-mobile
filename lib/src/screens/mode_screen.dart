import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../model.dart';
import '../theme/brand_tokens.dart';
import '../ui/app_icon.dart';
import '../ui/kit.dart';
import '../ui/route.dart';

/// Second and last onboarding step (`onboarding.rs::render_mode`): who can use the node, and the autostart offer.
class ModeScreen extends StatefulWidget {
  const ModeScreen({super.key, required this.model});

  final NodeModel model;

  @override
  State<ModeScreen> createState() => _ModeScreenState();
}

class _ModeScreenState extends State<ModeScreen> {
  bool _autostart = false;
  bool _busy = false;

  Future<void> _continue() async {
    setState(() => _busy = true);
    await widget.model.api.setAutostart(_autostart);
    await widget.model.markModeSeen();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final t = BrandTokens.of(context);

    Widget option({required String icon, required String title, required String text, required bool selected}) {
      final fg = selected ? t.text : t.textOff;

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? t.brandSoft : t.sunken,
          borderRadius: BorderRadius.circular(BrandTokens.radiusCard),
          border: Border.all(color: selected ? t.brand : t.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: AppIcon(icon, color: selected ? t.accent : fg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ts(fg, BrandTokens.textBody, weight: FontWeight.w600)),
                  Text(text, style: ts(selected ? t.text2 : fg, BrandTokens.textNote, height: 1.4)),
                ],
              ),
            ),
            if (selected) AppIcon(Ic.check, color: t.accent),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            child: Entry(
              id: 'mode',
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Center(child: StepDashes(current: 2, total: 2)),
                    const SizedBox(height: 16),
                    Text(s.modeTitle, style: ts(t.text, 24, weight: FontWeight.w600, height: 1.33)),
                    const SizedBox(height: 4),
                    Text(s.modeText, style: ts(t.text2, BrandTokens.textBody, height: 1.45)),
                    const SizedBox(height: 16),
                    option(icon: Ic.lock, title: s.modeOnlyMe, text: s.modeOnlyMeText, selected: true),
                    const SizedBox(height: 12),
                    option(icon: Ic.globe, title: s.modeParticipants, text: s.modeParticipantsText, selected: false),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Toggle(value: _autostart, onChanged: (v) => setState(() => _autostart = v)),
                        const SizedBox(width: 12),
                        Expanded(child: Text(s.settingsAutostartHint, style: ts(t.text2, BrandTokens.textNote))),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FlatButton(label: s.continueLabel, primary: true, icon: Ic.check, onTap: _busy ? null : _continue),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
