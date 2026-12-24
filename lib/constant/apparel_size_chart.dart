// lib/constant/apparel_size_chart.dart
//
// جدولِ راهنمای سایزِ لباسِ بالاتنه (تی‌شرت، پیراهن، ست). سایز حرفی است و از
// روی دورِ سینه‌ی خودِ بدن پیدا می‌شود، نه طولِ پا؛ برای همین از جدولِ کفش
// جداست.
//
// TODO(content): عددها محدوده‌ی رایجِ لباسِ ورزشیِ مردانه‌اند. پیش از فروشِ
// اولین لباسِ سایزدار باید با اندازه‌ی واقعیِ محصولاتِ پرشین‌بال تأیید شوند.

class ApparelSizeRow {
  const ApparelSizeRow(this.size, this.chestMin, this.chestMax);

  final String size;

  /// دورِ سینه‌ی بدن به سانتی‌متر
  final int chestMin;
  final int chestMax;
}

class ApparelSizeChart {
  ApparelSizeChart._();

  static const List<ApparelSizeRow> rows = [
    ApparelSizeRow('XS', 82, 87),
    ApparelSizeRow('S', 88, 94),
    ApparelSizeRow('M', 95, 102),
    ApparelSizeRow('L', 103, 111),
    ApparelSizeRow('XL', 112, 121),
    ApparelSizeRow('2XL', 122, 132),
  ];

  /// «xxl» و «2XL» یک سایزند.
  static String normalize(String size) {
    final s = size.trim().toUpperCase().replaceAll(' ', '');
    return s == 'XXL' ? '2XL' : s;
  }

  static ApparelSizeRow? bySize(String size) {
    final n = normalize(size);
    for (final r in rows) {
      if (r.size == n) return r;
    }
    return null;
  }

  /// بیرون از جدول → null
  static ApparelSizeRow? forChest(int cm) {
    for (final r in rows) {
      if (cm >= r.chestMin && cm <= r.chestMax) return r;
    }
    return null;
  }

  static const List<String> _keywords = [
    'لباس', 'تی شرت', 'تی‌شرت', 'تیشرت', 'پیراهن', 'هودی', 'سویشرت',
    'سوییشرت', 'گرمکن', 'shirt', 'hoodie', 'jersey',
  ];

  /// راهنما فقط وقتی می‌آید که محصول لباس باشد و دست‌کم یک سایزِ حرفی داشته
  /// باشد.
  static bool appliesTo({
    required String? categoryName,
    required String? productName,
    required Iterable<String> sizes,
  }) {
    final text = '${categoryName ?? ''} ${productName ?? ''}'.toLowerCase();
    if (!_keywords.any(text.contains)) return false;
    return sizes.any((s) => bySize(s) != null);
  }
}
