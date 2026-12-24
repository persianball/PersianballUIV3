// bloc/product/product_bloc.dart
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/ProductModel.dart';
import '../../services/product_service.dart';

part 'product_event.dart';
part 'product_state.dart';

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  ProductBloc() : super(ProductInitial()) {
    on<FetchProducts>((event, emit) async {
      emit(ProductLoading());
      try {
        final products = await ProductService.fetchProducts();
        emit(ProductLoaded(products));
        // لیست منتظرِ قیمت‌های جاافتاده نمی‌ماند؛ وقتی رسیدند کارت‌ها تازه
        // می‌شوند.
        final filled = await ProductService.fillMissingPrices(products);
        if (!identical(filled, products)) emit(ProductLoaded(filled));
      } catch (e) {
        emit(ProductError(e.toString()));
      }
    });
  }
}