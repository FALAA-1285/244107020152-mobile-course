import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/core/secure_screen.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:campus_notify/features/auth/presentation/pages/login_page.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_client_test.dart' show FakeTokenStore;

class RecordingAuthRepository implements AuthRepository {
  final List<String> emails = [];

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async {
    emails.add(email);
    if (password != 'benar123') {
      return (session: null, failure: const AuthFailure('salah'));
    }
    return (
      session: const AuthSession(access: 'a', refresh: 'r'),
      failure: null,
    );
  }

  @override
  Future<({String? renewedToken, Failure? failure})> refresh(String t) async =>
      (renewedToken: null, failure: const AuthFailure('n/a'));
}

void main() {
  late RecordingAuthRepository repo;
  late FakeTokenStore store;

  Future<void> pumpLogin(WidgetTester tester) async {
    repo = RecordingAuthRepository();
    store = FakeTokenStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
          tokenStoreProvider.overrideWithValue(store),
        ],
        child: const MaterialApp(home: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tidak ada kredensial bawaan: tombol login tanpa input ditolak', (
    tester,
  ) async {
    await pumpLogin(tester);
    await tester.tap(find.byKey(const Key('login-button')));
    await tester.pumpAndSettle();

    expect(find.text('Email tidak valid'), findsOneWidget);
    expect(find.text('Minimal 6 karakter'), findsOneWidget);
    // Versi minggu 8 langsung login sebagai user tetap tanpa input.
    expect(repo.emails, isEmpty);
  });

  testWidgets('kata sandi disembunyikan', (tester) async {
    await pumpLogin(tester);
    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('password-field')),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.obscureText, isTrue);
  });

  testWidgets('login memakai input pengguna dan menyimpan token', (
    tester,
  ) async {
    await pumpLogin(tester);
    await tester.enterText(
      find.byKey(const Key('email-field')),
      'mhs@kampus.ac.id',
    );
    await tester.enterText(find.byKey(const Key('password-field')), 'benar123');
    await tester.tap(find.byKey(const Key('login-button')));
    await tester.pumpAndSettle();

    expect(repo.emails, ['mhs@kampus.ac.id']);
    expect(store.access, 'a');
  });

  testWidgets('login gagal menampilkan pesan generik', (tester) async {
    await pumpLogin(tester);
    await tester.enterText(
      find.byKey(const Key('email-field')),
      'mhs@kampus.ac.id',
    );
    await tester.enterText(find.byKey(const Key('password-field')), 'salah12');
    await tester.tap(find.byKey(const Key('login-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Login gagal. Periksa email dan kata sandi.'),
      findsOneWidget,
    );
    expect(store.access, isNull);
  });

  testWidgets(
    'layar login mengaktifkan FLAG_SECURE dan melepasnya saat ditutup',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SecureScreen.channel,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SecureScreen.channel,
          null,
        ),
      );

      await pumpLogin(tester);
      expect(calls, ['enable']);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(calls, ['enable', 'disable']);
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
