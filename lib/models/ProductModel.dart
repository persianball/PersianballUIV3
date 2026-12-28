import 'package:characters/characters.dart';
import 'package:persian_ball/utils/has_content.dart';
import 'package:persian_ball/utils/json_parse.dart';

// core/model/Product.dart
class Product {
  final int id;
  final String? image;
  final int? price;
  final int? discountPercentage;
  final Category category;
  final String nameFarsi;
  final String? nameEnglish;
  final String? description;
  final bool published;
  final String createdAt;
  final List<String> images;
  final List<int> similarProducts;

  Product({
    required this.id,
    this.image,
    this.price,
    this.discountPercentage,
    required this.category,
    required this.nameFarsi,
    this.nameEnglish,
    this.description,
    required this.published,
    required this.createdAt,
    required this.images,
    required this.similarProducts,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      image: json['image'],
      price: json['price'],
      discountPercentage: json['discount_percentage'],
      category: Category.fromJson(json['category']),
      nameFarsi: json['name_farsi'],
      nameEnglish: json['name_english'],
      description: json['description'],
      published: json['published'],
      createdAt: json['created_at'],
      images: List<String>.from(json['images'] ?? []),
      similarProducts: List<int>.from(json['simillar_products'] ?? []),
    );
  }
}


class ProductDetail {
  final int id;
  final String? nameFarsi;
  final String? nameEnglish;
  final String? description;
  final String? image;
  final List<String> images;
  final int? price;
  final int? discountPercentage;
  final List<ProductVariant> variants;
  final String? video;
  final String? videoThumbnail;
  final Category category;
  final List<SimilarProduct> similarProducts;
  final double avgRate;

  /// تفکیک ستاره‌ای امتیازها (فیلد rating_distribution): ستاره → تعداد.
  /// پیش‌تر بک‌اند این را نمی‌داد و نمودار سمتِ کلاینت ساختگی بود.
  final Map<int, int> ratingDistribution;
  final List<ProductComment> comments;
  final String? editor;
  final List<FaqItem>? faqs;

  ProductDetail({
    required this.id,
    this.nameFarsi,
    this.nameEnglish,
    this.description,
    this.image,
    required this.images,
    this.price,
    this.discountPercentage,
    required this.variants,
    this.video,
    this.videoThumbnail,
    required this.category,
    required this.similarProducts,
    required this.avgRate,
    this.ratingDistribution = const {},
    required this.comments,
    this.editor,
    this.faqs
  });

  factory ProductDetail.fromJson(Map<String, dynamic> json) {
    return ProductDetail(
      id: json['id'],
      nameFarsi: json['name_farsi'],
      nameEnglish: json['name_english'],
      description: json['description'],
      image: json['image'],
      images: List<String>.from(json['images'] ?? []),
      price: json['price'],
      discountPercentage: json['discount_percentage'],
      variants: (json['variants'] as List? ?? const []).map((v) => ProductVariant.fromJson(v)).toList(),
      video: json['video'],
      videoThumbnail: json['video_thumbnail'],
      category: Category.fromJson(json['category']),
      similarProducts: (json['simillar_products'] as List? ?? const []).map((v) => SimilarProduct.fromJson(v)).toList(),
      avgRate: (json['avg_rate'] ?? 0.0).toDouble(),
      ratingDistribution: _ratingDistributionFrom(json['rating_distribution']),
      // تازه‌ترین نظر اول؛ بک‌اند از قدیم به جدید می‌فرستد
      comments: (json['comments'] as List? ?? const [])
          .map((v) => ProductComment.fromJson(v))
          .toList()
        ..sort((a, b) => b.createAt.compareTo(a.createAt)),
      editor: json['editor'] ?? "",
      faqs: (json['faqs'] as List? ?? const [])
          .map((v) => FaqItem.fromJson(v))
          .where((f) => hasContent(f.question) && hasContent(f.answer))
          .toList(),
    );
  }
}

class FaqItem {
  final String question;
  final String answer;

  FaqItem({required this.question, required this.answer});

  factory FaqItem.fromJson(Map<String, dynamic> json) {
    return FaqItem(
        question: (json['question'] ?? '').toString(),
        answer: (json['answer'] ?? '').toString(),
    );
  }
}

/// `{"1": 3, "2": 0, …}` را به `{1: 3, 2: 0, …}` تبدیل می‌کند.
/// کلیدها ممکن است رشته یا عدد باشند؛ هر دو پشتیبانی می‌شوند.
Map<int, int> _ratingDistributionFrom(dynamic raw) {
  if (raw is! Map) return const {};
  final out = <int, int>{};
  raw.forEach((k, v) {
    final star = k is int ? k : int.tryParse('$k');
    if (star == null || star < 1 || star > 5) return;
    out[star] = v is int ? v : (int.tryParse('$v') ?? 0);
  });
  return out;
}

class ProductComment {
  final String text;
  final String adminResponse;
  final String createAt;

  /// نام کاربریِ نویسنده‌ی نظر (فیلد username در پاسخ محصول).
  /// ممکن است خالی باشد.
  final String username;

  /// امتیازِ ۱ تا ۵ همین نظر. بک‌اند هنوز این را نمی‌فرستد (null).
  final int? rating;

  ProductComment({
    required this.text,
    required this.adminResponse,
    required this.createAt,
    this.username = '',
    this.rating,
  });

  /// بعضی نام‌های کاربری شماره‌ی موبایل‌اند (مثل 09034024306) و نمایشِ کاملشان
  /// زیر یک نظرِ عمومی، افشای اطلاعات شخصی است. این‌ها ماسک می‌شوند و بقیه
  /// دست‌نخورده نمایش داده می‌شوند.
  String get displayName {
    final u = username.trim();
    if (u.isEmpty) return 'کاربر پرشین بال';
    final digitsOnly = RegExp(r'^0?\d{10,11}$');
    if (digitsOnly.hasMatch(u) && u.length >= 7) {
      return '${u.substring(0, 4)}***${u.substring(u.length - 3)}';
    }
    return u;
  }

  /// حرفِ اولِ نام برای آواتار
  String get initial {
    final n = displayName.trim();
    return n.isEmpty ? '؟' : n.characters.first;
  }

  factory ProductComment.fromJson(Map<String, dynamic> json) {
    return ProductComment(
      text: (json['text'] ?? '').toString(),
      adminResponse: (json['admin_response'] ?? '').toString(),
      createAt: (json['created_at'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      rating: asInt(json['rating']),
    );
  }
}

/// اولین سایز موجود را برمی‌گرداند؛ اگر هیچ‌کدام موجود نبود، اولین سایز.
/// لیست خالی نتیجه null می‌دهد.
SizeVariant? firstAvailableSizeVariant(List<SizeVariant> sizes) {
  if (sizes.isEmpty) return null;
  for (final s in sizes) {
    if (s.inStock) return s;
  }
  return sizes.first;
}

/// رنگ و سایزی که صفحه‌ی محصول با آن باز می‌شود: اولین رنگی که سایزِ موجود
/// دارد. اگر هیچ رنگی موجود نبود، رنگِ اول.
(ProductVariant, SizeVariant?)? initialVariantOf(List<ProductVariant> variants) {
  if (variants.isEmpty) return null;
  final v = variants.firstWhere((v) => v.sizeVariants.any((s) => s.inStock),
      orElse: () => variants.first);
  return (v, firstAvailableSizeVariant(v.sizeVariants));
}

class ProductVariant {
  final String? image;
  final String? color;
  final String? colorRgb;
  final String? productName;
  final int id;
  final bool isActive;
  final List<SizeVariant> sizeVariants;
  final String? icon;
  final String? video;
  final List<String> images;

  ProductVariant({
    this.image,
    this.color,
    this.colorRgb,
    this.productName,
    required this.id,
    required this.isActive,
    required this.sizeVariants,
    this.icon,
    this.video,
    required this.images,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    final bool active = json['is_active'] ?? true;
    return ProductVariant(
      image: json['image'],
      color: json['color'],
      colorRgb: json['color_rgb'],
      productName: json['product_name'],
      id: requireInt(json['id'], 'product_variant.id'),
      isActive: active,
      sizeVariants: (json['size_variants'] as List? ?? const [])
          .map((v) => SizeVariant.fromJson(v, colorActive: active))
          .toList(),
      icon: json['icon'],
      video: json['video'],
      images: List<String>.from(json['images'] ?? []),
    );
  }
}

class SizeVariant {
  final String size;
  final int? discountPercentage;
  final int price;
  final int id;

  /// موجودی انبار این سایز (فیلد count در API)
  final int count;

  /// در پنلِ ادمین فعال است؟ سایزِ خاموش حتی با موجودی هم فروخته نمی‌شود.
  final bool isActive;

  SizeVariant({
    required this.id,
    required this.size,
    required this.discountPercentage,
    required this.price,
    this.count = 0,
    this.isActive = true,
  });

  bool get inStock => isActive && count > 0;

  /// موجودی کم: برای ایجاد حس فوریت و شفافیت با کاربر
  bool get isLowStock => inStock && count <= 3;

  factory SizeVariant.fromJson(Map<String, dynamic> json,
      {bool colorActive = true}) {
    return SizeVariant(
      id: requireInt(json['id'], 'size_variant.id'),
      size: json['size'],
      discountPercentage: asInt(json['discount_percentage']),
      price: asInt(json['price']) ?? 0,
      count: asInt(json['count']) ?? 0,
      isActive: colorActive && (json['is_active'] ?? true),
    );
  }
}

class Category {
  final String nameFarsi;
  final String? image;
  final int id;

  Category({required this.nameFarsi, this.image, required this.id});

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      nameFarsi: json['name_farsi'],
      image: json['image'],
      id: json['id'],
    );
  }
}

class SimilarProduct {
  final int id;
  final String nameFarsi;
  final String nameEnglish;
  final List<String> images;
  final String image;
  final int? discountPercentage;
  final int? price;

  SimilarProduct({
    required this.id,
    required this.nameFarsi,
    required this.nameEnglish,
    required this.images,
    required this.image,
    this.discountPercentage,
    this.price,
  });

  factory SimilarProduct.fromJson(Map<String, dynamic> json) {
    return SimilarProduct(
      id: json['id'],
      nameFarsi: json['name_farsi'],
      nameEnglish: json['name_english'] ?? '',
      images: List<String>.from(json['images'] ?? []),
      image: json['image'] ?? '',
      discountPercentage: json['discount_percentage'],
      price: json['price'],
    );
  }
}

class ColorVariant {
  final String color;
  final String colorCode;
  final String? imageUrl;

  ColorVariant({required this.color, required this.colorCode, this.imageUrl});
}


