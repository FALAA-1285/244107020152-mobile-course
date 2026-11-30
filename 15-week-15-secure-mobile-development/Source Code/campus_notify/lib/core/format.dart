library;

/// Pure utility functions for formatting dates and parsing routes.
/// These functions do not depend on Flutter widgets or external frameworks.

/// Memformat objek DateTime menjadi string tanggal standar YYYY-MM-DD
String formatDate(DateTime? date) {
  if (date == null) return '-';
  final year = date.year.toString();
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Route yang boleh dibuka dari payload push notification (allow-list).
final _allowedRoutes = [RegExp(r'^/$'), RegExp(r'^/pengumuman/\d{1,9}$')];

/// Mengekstrak dan memvalidasi rute dari payload push notification.
///
/// Payload berasal dari luar aplikasi, jadi hanya route di allow-list yang
/// diterima; selain itu kembali ke beranda.
String routeFromMessage(Map<String, dynamic> data) {
  final raw = data['route']?.toString().trim() ?? '/';
  final route = raw.startsWith('/') ? raw : '/$raw';
  final allowed = _allowedRoutes.any((pattern) => pattern.hasMatch(route));
  return allowed ? route : '/';
}
