import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'src/app.dart';
import 'src/native.dart';
import 'src/node_api.dart';
import 'src/perf.dart';
import 'src/rust/api.dart' as api;
import 'src/rust/frb_generated.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  startPerfProbe();
  await RustLib.init();
  // Android keeps secrets in a private file; iOS uses the Keychain.
  await api.init(
    dataDir: await NativeBridge.dataDir(),
    secrets: Platform.isIOS ? api.SecretStorage.auto : api.SecretStorage.file,
  );
  runApp(NodeApp(api: RustNodeApi()));
}
