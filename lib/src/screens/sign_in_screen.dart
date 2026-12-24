import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../model.dart';
import '../rust/signin.dart';
import '../status_view.dart';
import '../theme/brand_tokens.dart';
import '../ui/app_icon.dart';
import '../ui/kit.dart';
import '../ui/route.dart';

/// First step of onboarding (`onboarding.rs`): sign in through the browser. The deep link brings the browser back
/// to the app; the loopback flow (as on the desktop) is the fallback while the server does not accept the deep link.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.model});

  final NodeModel model;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  bool _waiting = false;
  bool _copied = false;
  String? _error;
  String? _url;
  StreamSubscription<Uri>? _links;

  /// Counts sign-ins and cancels. Whatever an earlier attempt still reports (the loopback listener fails minutes after a
  /// cancel) must not touch the current one.
  int _attempt = 0;

  @override
  void dispose() {
    _links?.cancel();
    super.dispose();
  }

  Future<void> _begin() async {
    final api = widget.model.api;
    final attempt = ++_attempt;

    setState(() {
      _waiting = true;
      _copied = false;
      _error = null;
    });

    try {
      final start = await api.beginSignIn();

      if (attempt != _attempt) return;

      _url = start.url;

      if (start.mode == SignInMode.deepLink) {
        _links?.cancel();
        _links = api.deepLinks().listen((uri) async {
          try {
            await api.completeDeepLink(uri.toString());
          } catch (error) {
            _fail(error, attempt);
          }
        });
      }

      await api.openUrl(start.url);

      // The loopback listener answers when the browser comes back; the status stream moves the app on after that.
      if (start.mode == SignInMode.loopback) await api.finishLoopbackSignIn();
    } catch (error) {
      _fail(error, attempt);
    }
  }

  void _fail(Object error, int attempt) {
    if (attempt != _attempt) return;

    widget.model.api.cancelSignIn();
    _links?.cancel();

    if (mounted) {
      setState(() {
        _waiting = false;
        _error = error.toString();
      });
    }
  }

  void _cancel() {
    _attempt++;
    widget.model.api.cancelSignIn();
    _links?.cancel();
    setState(() {
      _waiting = false;
      _error = null;
    });
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _url ?? ''));

    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final t = BrandTokens.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            child: Entry(
              id: _waiting,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LogoOrb(spinning: _waiting),
                    const SizedBox(height: 16),
                    Text(
                      _waiting ? s.signInWaiting : s.signInTitle,
                      textAlign: TextAlign.center,
                      style: ts(t.text, 24, weight: FontWeight.w600, height: 1.33),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _waiting ? s.signInWaitingText : s.signInText,
                      textAlign: TextAlign.center,
                      style: ts(t.text2, BrandTokens.textBody, height: 1.45),
                    ),
                    const SizedBox(height: 8),
                    // Jobs come from RunHarvester and leave through this phone.
                    const RouteStrip(tone: Tone.live, animate: false),
                    const SizedBox(height: 8),
                    if (_waiting)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          FlatButton(label: s.signInCancel, onTap: _cancel),
                          FlatButton(
                            label: _copied ? s.signInLinkCopied : s.signInCopyLink,
                            icon: _copied ? Ic.check : Ic.copy,
                            onTap: _copy,
                          ),
                        ],
                      )
                    else
                      FlatButton(label: s.signInButton, primary: true, icon: Ic.external, onTap: _begin),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Align(alignment: Alignment.centerLeft, child: Note(text: s.signInFailed(_error!))),
                    ],
                    const SizedBox(height: 16),
                    const StepDashes(current: 1, total: 2),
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
