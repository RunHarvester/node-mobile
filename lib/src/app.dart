import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'model.dart';
import 'node_api.dart';
import 'rust/api.dart';
import 'screens/mode_screen.dart';
import 'screens/shell.dart';
import 'screens/sign_in_screen.dart';
import 'theme/app_theme.dart';

/// The whole app hangs off the node's status stream: signed out shows sign-in, then the one-time mode step, then the
/// tabs. The [NodeApi] is injected so tests can drive the UI without the Rust library.
class NodeApp extends StatefulWidget {
  const NodeApp({super.key, required this.api});

  final NodeApi api;

  @override
  State<NodeApp> createState() => _NodeAppState();
}

class _NodeAppState extends State<NodeApp> {
  late final NodeModel _model = NodeModel(widget.api)..start();

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ModelScope(
      model: _model,
      child: MaterialApp(
        onGenerateTitle: (context) => AppStrings.of(context).appName,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        // Dark by default, like the Windows app.
        themeMode: ThemeMode.dark,
        localizationsDelegates: const [
          AppStrings.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppStrings.supportedLocales,
        home: ListenableBuilder(
          listenable: _model,
          builder: (context, _) {
            final status = _model.status;

            if (status == null || _model.modeSeen == null) return const Scaffold(body: SizedBox.shrink());
            if (status.kind == StatusKind.signedOut) return SignInScreen(model: _model);
            if (_model.modeSeen == false) return ModeScreen(model: _model);

            return const Shell();
          },
        ),
      ),
    );
  }
}
