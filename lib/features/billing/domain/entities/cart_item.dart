import 'package:equatable/equatable.dart';
import 'package:billing_app/features/product/domain/entities/product.dart';

class CartItem extends Equatable {
  final Product product;
  final double quantity;
  final bool isQuickAmount;

  const CartItem({
    required this.product,
    this.quantity = 1.0,
    this.isQuickAmount = false,
  });

  double get total => product.price * quantity;
  double get totalCost => product.costPrice * quantity;
  double get profit => total - totalCost;

  String formattedQuantity() {
    if (product.isWeighted) {
      return '${product.formatQuantity(quantity)} kg';
    }
    return quantity.round().toString();
  }

  CartItem copyWith({
    Product? product,
    double? quantity,
    bool? isQuickAmount,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      isQuickAmount: isQuickAmount ?? this.isQuickAmount,
    );
  }

  @override
  List<Object> get props => [product, quantity, isQuickAmount];
}
