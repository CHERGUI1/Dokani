import 'package:equatable/equatable.dart';

class ProductUnit {
  static const String piece = 'piece';
  static const String kg = 'kg';
}

class Product extends Equatable {
  final String id;
  final String name;
  final String barcode;
  final double price;
  final double costPrice;
  final double stock;
  final String unit;
  final bool isQuickItem;
  final String imageUrl;

  const Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.price,
    this.costPrice = 0.0,
    this.stock = 0.0,
    this.unit = ProductUnit.piece,
    this.isQuickItem = false,
    this.imageUrl = '',
  });

  bool get isWeighted => unit == ProductUnit.kg;
  double get unitProfit => price - costPrice;

  String formatQuantity(double qty) {
    if (isWeighted) {
      if (qty == qty.roundToDouble()) {
        return qty.toStringAsFixed(0);
      }
      final fixed = qty.toStringAsFixed(3);
      return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
    }
    return qty.round().toString();
  }

  Product copyWith({
    String? id,
    String? name,
    String? barcode,
    double? price,
    double? costPrice,
    double? stock,
    String? unit,
    bool? isQuickItem,
    String? imageUrl,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      price: price ?? this.price,
      costPrice: costPrice ?? this.costPrice,
      stock: stock ?? this.stock,
      unit: unit ?? this.unit,
      isQuickItem: isQuickItem ?? this.isQuickItem,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        barcode,
        price,
        costPrice,
        stock,
        unit,
        isQuickItem,
        imageUrl,
      ];
}
