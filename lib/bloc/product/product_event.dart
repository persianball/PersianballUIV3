// bloc/product/product_event.dart
part of 'product_bloc.dart';

abstract class ProductEvent extends Equatable {
  const ProductEvent();

  @override
  List<Object?> get props => [];
}

class FetchProducts extends ProductEvent {
  const FetchProducts({this.done});

  /// وقتی درخواست تمام شد با نتیجه‌اش (موفق یا نه) کامل می‌شود.
  final Completer<bool>? done;
}
