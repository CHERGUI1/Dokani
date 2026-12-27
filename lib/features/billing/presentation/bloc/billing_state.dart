part of 'billing_bloc.dart';

class BillingState extends Equatable {
  final List<CartItem> cartItems;
  final String? error;
  final int errorVersion;
  final Product? pendingWeightedProduct;
  final int pendingWeightedVersion;
  final bool isProcessing;
  final bool isPrinting;
  final bool printSuccess;
  final bool saleSuccess;

  const BillingState({
    this.cartItems = const [],
    this.error,
    this.errorVersion = 0,
    this.pendingWeightedProduct,
    this.pendingWeightedVersion = 0,
    this.isProcessing = false,
    this.isPrinting = false,
    this.printSuccess = false,
    this.saleSuccess = false,
  });

  double get totalAmount => cartItems.fold(0.0, (sum, item) => sum + item.total);
  double get totalCost =>
      cartItems.fold(0.0, (sum, item) => sum + item.totalCost);
  double get totalProfit => totalAmount - totalCost;

  BillingState copyWith({
    List<CartItem>? cartItems,
    String? error,
    bool clearError = false,
    int? errorVersion,
    Product? pendingWeightedProduct,
    bool clearPendingWeighted = false,
    int? pendingWeightedVersion,
    bool? isProcessing,
    bool? isPrinting,
    bool? printSuccess,
    bool? saleSuccess,
  }) {
    return BillingState(
      cartItems: cartItems ?? this.cartItems,
      error: clearError ? null : (error ?? this.error),
      errorVersion: errorVersion ?? this.errorVersion,
      pendingWeightedProduct: clearPendingWeighted
          ? null
          : (pendingWeightedProduct ?? this.pendingWeightedProduct),
      pendingWeightedVersion:
          pendingWeightedVersion ?? this.pendingWeightedVersion,
      isProcessing: isProcessing ?? this.isProcessing,
      isPrinting: isPrinting ?? this.isPrinting,
      printSuccess: printSuccess ?? this.printSuccess,
      saleSuccess: saleSuccess ?? this.saleSuccess,
    );
  }

  @override
  List<Object?> get props => [
        cartItems,
        error,
        errorVersion,
        pendingWeightedProduct,
        pendingWeightedVersion,
        isProcessing,
        isPrinting,
        printSuccess,
        saleSuccess,
      ];
}
