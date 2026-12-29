// bloc/product/product_bloc.dart
import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/ProductModel.dart';
import '../../services/product_service.dart';

part 'product_event.dart';
part 'product_state.dart';

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  ProductBloc() : super(ProductInitial()) {
    on<FetchProducts>((event, emit) async {
      // تازه‌سازی: محصولاتِ روی صفحه تا رسیدنِ فهرستِ تازه می‌مانند و اگر
      // درخواست شکست بخورد پاک نمی‌شوند.
      final hadProducts = state is ProductLoaded;
      if (!hadProducts) emit(ProductLoading());
      try {
        final products = await ProductService.fetchProducts();
        emit(ProductLoaded(products));
        event.done?.complete(true);
      } catch (e) {
        if (!hadProducts) emit(ProductError(e.toString()));
        event.done?.complete(false);
      }
    });
  }
}