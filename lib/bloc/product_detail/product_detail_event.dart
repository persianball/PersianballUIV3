
import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:persian_ball/models/ProductModel.dart';

abstract class ProductDetailEvent extends Equatable {
  const ProductDetailEvent();

  @override
  List<Object?> get props => [];
}

class FetchProductDetail extends ProductDetailEvent {
  final int productId;

  /// کش را دور می‌زند (کشیدن برای تازه‌سازی).
  final bool refresh;

  /// وقتی درخواست تمام شد با نتیجه‌اش (موفق یا نه) کامل می‌شود.
  final Completer<bool>? done;

  const FetchProductDetail(this.productId, {this.refresh = false, this.done});

  @override
  List<Object?> get props => [productId, refresh];
}

class ChangeProductColorEvent extends ProductDetailEvent{
  final ProductVariant prdouctVar;
  final SizeVariant? productSize;


  const ChangeProductColorEvent(this.prdouctVar,this.productSize);

  @override
  List<Object?> get props => [prdouctVar];

}

class ChangeProductSizeEvent extends ProductDetailEvent{
  final ProductVariant productVariant;
  final SizeVariant productSize;

  const ChangeProductSizeEvent(this.productVariant,this.productSize);

  @override
  List<Object?> get props => [productVariant,productSize];

}