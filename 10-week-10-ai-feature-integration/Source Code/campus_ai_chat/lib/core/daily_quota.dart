/// Batas jumlah request AI per hari untuk mengendalikan biaya.
///
/// Disimpan di memori: cukup untuk demo; pada produksi batas harus juga
/// ditegakkan di backend karena klien dapat dimodifikasi.
class DailyQuota {
  DailyQuota({this.limit = 20, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final int limit;
  final DateTime Function() _clock;
  DateTime? _day;
  int _used = 0;

  int get remaining {
    _resetIfNewDay();
    return limit - _used;
  }

  /// Mengembalikan `true` dan mencatat pemakaian jika kuota masih ada.
  bool tryConsume() {
    _resetIfNewDay();
    if (_used >= limit) return false;
    _used++;
    return true;
  }

  void _resetIfNewDay() {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    if (_day != today) {
      _day = today;
      _used = 0;
    }
  }
}
