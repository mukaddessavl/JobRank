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
