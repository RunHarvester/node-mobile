import 'package:flutter/widgets.dart' show SizedBox;
import 'package:runharvester_node/src/ui/controls.dart' show FlatTabBar;
import 'package:flutter_test/flutter_test.dart';
import 'package:runharvester_node/src/app.dart';
import 'package:runharvester_node/src/node_api.dart' show AppUpdate;
import 'package:runharvester_node/src/rust/api.dart';

import 'fake_node_api.dart';

void main() {
  testWidgets('renders sign-in while signed out, then the home screen once the node is online', (tester) async {
    final api = FakeNodeApi();

    await tester.pumpWidget(NodeApp(api: api));
    await tester.pump();

    api.statuses.add(status(StatusKind.signedOut));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Use this phone as your own proxy'), findsOneWidget);
    expect(find.text('Sign in with browser'), findsOneWidget);

    api.statuses.add(status(StatusKind.onlinePrivate));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    // Home: the state is a title plus a reason, and the four tabs are there.
    expect(find.text('Sharing'), findsOneWidget);
    expect(find.text('Your RunHarvester jobs reach websites through this phone.'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    // "Access" and "Limits" are also captions of the facts panel.
    expect(find.text('Access'), findsWidgets);
    expect(find.text('Limits'), findsWidgets);
    expect(find.byType(FlatTabBar), findsOneWidget);

    // Unmount so the orb's repeating animation does not outlive the test.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a cancelled sign-in that fails later does not cancel the one that replaced it', (tester) async {
    final api = FakeNodeApi()..loopback = true;

    await tester.pumpWidget(NodeApp(api: api));
    await tester.pump();
    api.statuses.add(status(StatusKind.signedOut));
    await tester.pump(const Duration(milliseconds: 50));

    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pump(const Duration(milliseconds: 500));
    }

    await tap('Sign in with browser');
    await tap('Cancel');
    await tap('Sign in with browser');
    api.calls.clear();
    api.loopbackWaits.first.completeError('timed out waiting for the browser');
    await tester.pump(const Duration(milliseconds: 500));

    expect(api.loopbackWaits, hasLength(2));
    expect(api.calls, isNot(contains('cancelSignIn')));
    expect(find.text('Cancel'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shows the one-time mode step after the first sign-in', (tester) async {
    final api = FakeNodeApi(modeSeenAlready: false);

    await tester.pumpWidget(NodeApp(api: api));
    await tester.pump();
    api.statuses.add(status(StatusKind.connecting));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Who can use this node?'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Who can use this node?'), findsNothing);
    expect(api.modeSeenAlready, isTrue);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('"Turn on" after Replaced starts the node, "Retry now" reconnects it', (tester) async {
    // The switch is still on (isRunning) when the state arrives: the old code treated the tap as "turn off".
    final api = FakeNodeApi();

    await tester.pumpWidget(NodeApp(api: api));
    await tester.pump();
    api.statuses.add(status(StatusKind.replaced));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.text('Start sharing'));
    await tester.pump(const Duration(milliseconds: 50));

    expect(api.calls, contains('startNode'));
    expect(api.calls, isNot(contains('stopNode')));

    api.statuses.add(status(StatusKind.gatewayUnreachable));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Retry now'));
    await tester.pump(const Duration(milliseconds: 50));

    expect(api.calls, contains('retryNode'));

    // Let the press tint's release timer fire.
    await tester.pump(const Duration(milliseconds: 200));

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Play update banner walks from the offer through the download to the restart', (tester) async {
    final api = FakeNodeApi()..update = AppUpdate.available;

    await tester.pumpWidget(NodeApp(api: api));
    await tester.pump();
    api.statuses.add(status(StatusKind.onlinePrivate));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Update available'), findsOneWidget);

    await tester.tap(find.text('Update'));
    await tester.pump(const Duration(milliseconds: 50));

    expect(api.calls, contains('downloadUpdate'));
    expect(find.text('Downloading the update…'), findsOneWidget);

    api.updateDownload.complete(true);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Restart to update'));
    await tester.pump(const Duration(milliseconds: 50));

    expect(api.calls, contains('installUpdate'));

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no update banner when Play has nothing, is not the installer or fails', (tester) async {
    // `none` is what the Android side answers off Google Play; a failing check must be as quiet.
    for (final fails in [false, true]) {
      final api = FakeNodeApi()..updateCheckFails = fails;

      await tester.pumpWidget(NodeApp(api: api));
      await tester.pump();
      api.statuses.add(status(StatusKind.onlinePrivate));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Sharing'), findsOneWidget);
      expect(find.text('Update available'), findsNothing);
      expect(find.text('Restart to update'), findsNothing);

      await tester.pumpWidget(const SizedBox());
    }
  });
}
