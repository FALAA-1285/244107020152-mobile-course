import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_app/latihan_mandiri.dart';
import 'package:my_first_app/main.dart';

void main() {
  testWidgets('Profil Mahasiswa menampilkan nama dan NIM', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Profil Mahasiswa'), findsOneWidget);
    expect(find.text('Ahmad Falahi'), findsOneWidget);
    expect(find.text('NIM: 244107020152'), findsOneWidget);
  });

  group('Latihan mandiri Dart', () {
    test('hitungLuasPersegiPanjang mengalikan panjang dan lebar', () {
      expect(hitungLuasPersegiPanjang(4, 7), 28);
      expect(hitungLuasPersegiPanjang(2.5, 2), 5);
    });

    test('Profil tanpa email ditangani dengan aman', () {
      final profil = Profil(nama: 'Ahmad Falahi', nim: '244107020152');
      expect(profil.email, isNull);
      expect(profil.ringkasan(), contains('Tidak ada email'));
    });
  });
}
