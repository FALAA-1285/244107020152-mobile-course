import 'package:flutter_test/flutter_test.dart';
import 'package:release_monitor/domain/is_valid_task_title.dart';

void main() {
  group('isValidTaskTitle', () {
    test('menerima judul yang berisi teks', () {
      expect(isValidTaskTitle('Belajar Flutter'), isTrue);
    });

    test('menolak teks kosong atau hanya spasi', () {
      expect(isValidTaskTitle(''), isFalse);
      expect(isValidTaskTitle('   '), isFalse);
      expect(isValidTaskTitle('\n\t'), isFalse);
    });

    test('nilai batas: tepat $maxTaskTitleLength karakter diterima', () {
      // Arrange
      final title = 'a' * maxTaskTitleLength;
      // Act
      final valid = isValidTaskTitle(title);
      // Assert
      expect(valid, isTrue);
    });

    test('nilai batas: ${maxTaskTitleLength + 1} karakter ditolak', () {
      expect(isValidTaskTitle('a' * (maxTaskTitleLength + 1)), isFalse);
    });

    test('spasi awal/akhir tidak dihitung dalam panjang', () {
      expect(isValidTaskTitle('  ${'a' * maxTaskTitleLength}  '), isTrue);
    });
  });

  group('validateTaskTitle', () {
    test('memberi pesan yang sesuai untuk tiap kesalahan', () {
      expect(validateTaskTitle(' '), 'Judul tugas tidak boleh kosong');
      expect(
        validateTaskTitle('a' * 51),
        'Judul maksimal $maxTaskTitleLength karakter',
      );
      expect(validateTaskTitle('Baca materi'), isNull);
    });
  });
}
