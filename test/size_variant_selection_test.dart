import 'package:flutter_test/flutter_test.dart';
import 'package:persian_ball/models/ProductModel.dart';

SizeVariant _s(String size, int count) =>
    SizeVariant(id: size.hashCode, size: size, discountPercentage: 0, price: 1000, count: count);

void main() {
  test('اگر سایز اول ناموجود باشد، اولین سایز موجود انتخاب می‌شود', () {
    final sizes = [_s('39', 0), _s('40', 0), _s('41', 5)];
    expect(firstAvailableSizeVariant(sizes)!.size, '41');
  });

  test('اگر سایز اول موجود باشد، همان انتخاب می‌شود', () {
    final sizes = [_s('39', 2), _s('40', 7)];
    expect(firstAvailableSizeVariant(sizes)!.size, '39');
  });

  test('اگر هیچ سایزی موجود نباشد، سایز اول برگردانده می‌شود', () {
    final sizes = [_s('39', 0), _s('40', 0)];
    expect(firstAvailableSizeVariant(sizes)!.size, '39');
  });

  test('لیست خالی نتیجه null می‌دهد', () {
    expect(firstAvailableSizeVariant([]), isNull);
  });

  test('سایزِ غیرفعال با موجودی هم فروختنی نیست و رنگِ اولیه از آن رد می‌شود', () {
    Map<String, dynamic> color(int id, bool colorOn, bool sizeOn) => {
          'id': id,
          'is_active': colorOn,
          'size_variants': [
            {'id': id * 10, 'size': '38', 'price': 1000, 'count': 5, 'is_active': sizeOn},
          ],
        };
    ProductVariant v(int id, bool colorOn, bool sizeOn) =>
        ProductVariant.fromJson(color(id, colorOn, sizeOn));

    expect(v(1, true, false).sizeVariants.single.inStock, isFalse);
    expect(v(1, false, true).sizeVariants.single.inStock, isFalse);
    final picked = initialVariantOf([v(1, true, false), v(2, true, true)])!;
    expect(picked.$1.id, 2);
    expect(picked.$2!.id, 20);
    expect(initialVariantOf([v(1, true, false)])!.$1.id, 1);
    expect(initialVariantOf([]), isNull);
  });

  test('inStock و isLowStock درست محاسبه می‌شوند', () {
    expect(_s('42', 0).inStock, isFalse);
    expect(_s('42', 2).isLowStock, isTrue);
    expect(_s('42', 9).isLowStock, isFalse);
  });
}
