// core/services/ProductService.dart
import 'package:persian_ball/core/timed_cache.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constant/urls.dart';
import '../models/ProductModel.dart';

class ProductService {
  static const String baseUrl = URLs.baseUrl; // تغییر بده

  static Future<List<Product>> fetchProducts() async {
    try {
      final response = await http.get(Uri.parse(baseUrl+"/v2/product/product/"));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> results = data['results'];
        return results.map((json) => Product.fromJson(json)).toList();
      } else {
        throw Exception('خطا در بارگذاری محصولات');
      }
    } catch (e) {
      throw Exception('عدم دسترسی به سرور');
    }
  }

  /// قیمتِ محصول‌هایی را که لیست بدونِ قیمت داده از جزییاتشان پر می‌کند.
  ///
  /// بک‌اند برای بعضی محصول‌ها (مثلاً «کفش فلو») در لیست price را null می‌دهد
  /// ولی در جزییات قیمت دارد، و کارت به‌جای قیمت «مشاهده» نشان می‌داد. وقتی
  /// لیست درست شود این تابع خودبه‌خود هیچ درخواستی نمی‌فرستد. خطای یک محصول
  /// فقط همان را بی‌قیمت می‌گذارد. اگر چیزی عوض نشد همان لیست برمی‌گردد.
  static Future<List<Product>> fillMissingPrices(
    List<Product> products, {
    Future<ProductDetail> Function(int id)? loadDetail,
  }) async {
    final load = loadDetail ?? fetchProductDetail;
    final found = <int, (int, int?)>{};
    await Future.wait([
      for (final p in products)
        if ((p.price ?? 0) <= 0)
          () async {
            try {
              final d = await load(p.id);
              // همان سایزی که صفحه‌ی محصول با آن باز می‌شود، تا قیمتِ کارت
              // و صفحه یکی باشد؛ price خودِ محصول ممکن است مالِ سایزی
              // خاموش باشد.
              final size = initialVariantOf(d.variants)?.$2;
              final price = size?.price ?? d.price ?? 0;
              if (price > 0) {
                found[p.id] = (
                  price,
                  size == null ? d.discountPercentage : size.discountPercentage
                );
              }
            } catch (_) {
              // بدونِ قیمت می‌ماند
            }
          }(),
    ]);
    if (found.isEmpty) return products;
    return [
      for (final p in products)
        found.containsKey(p.id)
            ? p.withPrice(found[p.id]!.$1, found[p.id]!.$2)
            : p,
    ];
  }

  static final TimedCache<int, ProductDetail> _detailCache = TimedCache();

  static ProductDetail? cachedProductDetail(int productId) =>
      _detailCache.peek(productId);

  static Future<ProductDetail> fetchProductDetail(int productId,
          {bool refresh = false}) =>
      _detailCache.get(productId, () => _loadProductDetail(productId),
          refresh: refresh);

  static Future<ProductDetail> _loadProductDetail(int productId) async {
    try {
      final response = await http.get(
        Uri.parse('${URLs.baseUrl}/v2/product/product/${productId}/'),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return  ProductDetail.fromJson(data);
      } else {
        throw Exception('خطا در بارگذاری محصولات');
      }
    } catch (e) {
      throw Exception('عدم دسترسی به سرور');
    }
  }
}
