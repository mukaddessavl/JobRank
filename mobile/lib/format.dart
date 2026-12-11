const _months = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', //
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];

/// 12740 -> 12.740
String formatScore(int value) =>
    value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');

/// 7–13 Aralık 2026
String formatWeek(DateTime monday) {
  // Gün ekleme, saat değişimlerinden etkilenmesin diye takvim alanlarıyla yapılır.
  final sunday = DateTime(monday.year, monday.month, monday.day + 6);
  final start = switch (monday) {
    _ when monday.year != sunday.year =>
      '${monday.day} ${_months[monday.month - 1]} ${monday.year} – ',
    _ when monday.month != sunday.month => '${monday.day} ${_months[monday.month - 1]} – ',
    _ => '${monday.day}–',
  };
  return '$start${sunday.day} ${_months[sunday.month - 1]} ${sunday.year}';
}

/// Türkçe büyük harf: i -> İ, ı -> I.
String upperFirst(String letter) => letter == 'i' ? 'İ' : letter.toUpperCase();

/// Haftanın (Pazartesi 00:00, İstanbul) bitmesine kalan süre: "2 gün 4 saat".
String formatWeekLeft(DateTime monday, DateTime now) {
  // Türkiye yıl boyunca UTC+3 kullanır.
  final end = DateTime.utc(
    monday.year,
    monday.month,
    monday.day + 7,
  ).subtract(const Duration(hours: 3));
  final left = end.difference(now);
  if (left.inMinutes <= 0) return '0 dakika';
  if (left.inDays > 0) return '${left.inDays} gün ${left.inHours % 24} saat';
  if (left.inHours > 0) return '${left.inHours} saat ${left.inMinutes % 60} dakika';
  return '${left.inMinutes} dakika';
}
