// bloc/product_detail/product_detail_bloc.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:persian_ball/bloc/product_detail/product_detail_event.dart';
import 'package:persian_ball/bloc/product_detail/product_detail_state.dart';
import '../../services/product_service.dart';

class ProductDetailBloc extends Bloc<ProductDetailEvent, ProductDetailState> {
  ProductDetailBloc() : super(ProductDetailInitial()) {
    on<FetchProductDetail>((event, emit) async {
      // محصولی که تازه دیده شده فوراً نشان داده می‌شود، بدونِ اسکلتِ بارگذاری.
      final cached = event.refresh
          ? null
          : ProductService.cachedProductDetail(event.productId);
      if (cached != null) {
        emit(ProductDetailLoaded(cached));
        event.done?.complete(true);
        return;
      }
      // هنگامِ تازه‌سازی محصولِ روی صفحه می‌ماند، حتی اگر درخواست شکست بخورد
      final hadProduct = event.refresh && state is ProductDetailLoaded;
      if (!hadProduct) emit(ProductDetailLoading());

      try {
        final product = await ProductService.fetchProductDetail(
            event.productId,
            refresh: event.refresh);
        emit(ProductDetailLoaded(product));
        event.done?.complete(true);
      } catch (e) {
        if (!hadProduct) emit(ProductDetailError(e.toString()));
        event.done?.complete(false);
      }


    });

  }
}

class ProductDetailVariantBloc extends Bloc<ProductDetailEvent, ProductDetailState> {
  ProductDetailVariantBloc() : super(ProductDetailInitial()) {


    on<ChangeProductColorEvent>((event, emit) async {
      emit(ProductDetailChangedState(event.prdouctVar,event.productSize));
      // رنگی که سایز ندارد (مثلاً جاتوپی) فقط تغییرِ رنگ است
      final size = event.productSize;
      if (size != null) {
        emit(ProductDetailSizeChanged(event.prdouctVar, size));
      }

    });


    on<ChangeProductSizeEvent>((event, emit) async {
      emit(ProductDetailSizeChanged(event.productVariant,event.productSize));
    });
  }
}