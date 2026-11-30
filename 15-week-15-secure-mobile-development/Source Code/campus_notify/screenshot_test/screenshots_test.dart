import 'package:campus_notify/features/auth/presentation/pages/login_page.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/api_client_test.dart' show FakeTokenStore;
import '../test/login_page_test.dart' show RecordingAuthRepository;
import 'screenshot_helper.dart';

Future<void> _open(WidgetTester tester) async {
  usePhoneSize(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(RecordingAuthRepository()),
        tokenStoreProvider.overrideWithValue(FakeTokenStore()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo),
        home: const LoginPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('01 login tanpa kredensial bawaan', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('login-button')));
    await tester.pumpAndSettle();
    await capture(tester, '01-login-validasi-tanpa-kredensial-bawaan.png');
  });

  testWidgets('02 login gagal pesan generik', (tester) async {
    await _open(tester);
    await tester.enterText(
      find.byKey(const Key('email-field')),
      'mhs@kampus.ac.id',
    );
    await tester.enterText(find.byKey(const Key('password-field')), 'salah12');
    await tester.tap(find.byKey(const Key('login-button')));
    await tester.pumpAndSettle();
    await capture(tester, '02-login-gagal-pesan-generik.png');
  });
}
