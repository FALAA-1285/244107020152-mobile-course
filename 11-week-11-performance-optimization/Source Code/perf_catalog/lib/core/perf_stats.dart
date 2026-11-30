import 'dart:async';

/// Penghitung sederhana untuk mengukur jumlah build dan timer aktif.
/// Dipakai oleh test sebagai bukti before/after (bukan untuk produksi).
class PerfStats {
  PerfStats._();

  static int beforeTileBuilds = 0;
  static int afterTileBuilds = 0;

  /// Timer halaman "Sebelum" yang tidak pernah di-cancel (kebocoran).
  static final List<Timer> leakedTimers = [];

  static void reset() {
    beforeTileBuilds = 0;
    afterTileBuilds = 0;
    for (final t in leakedTimers) {
      t.cancel();
    }
    leakedTimers.clear();
  }
}
