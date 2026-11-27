import 'package:flutter/foundation.dart';

class CartItem {
  final String productId;
  final String name;
  final String? imageUrl;
  final num unitPrice;
  int quantity;

  CartItem({
    required this.productId,
    required this.name,
    required this.unitPrice,
    this.imageUrl,
    this.quantity = 1,
  });

  num get subtotal => unitPrice * quantity;
}

class CartController extends ChangeNotifier {
  CartController._();

  static final CartController instance = CartController._();

  String? businessId;
  String? businessName;
  double? deliveryLatitude;
  double? deliveryLongitude;
  String? deliveryQuoteId;
  int? deliveryFee;
  double? deliveryDistanceKm;
  int? deliveryDurationMinutes;
  final List<CartItem> items = [];

  num get estimatedTotal => subtotal + (deliveryFee ?? 0);

  void setDeliveryQuote({
    required String quoteId,
    required int fee,
    required double distanceKm,
    required int durationMinutes,
  }) {
    deliveryQuoteId = quoteId;
    deliveryFee = fee;
    deliveryDistanceKm = distanceKm;
    deliveryDurationMinutes = durationMinutes;
    notifyListeners();
  }

  void clearDeliveryQuote() {
    deliveryQuoteId = null;
    deliveryFee = null;
    deliveryDistanceKm = null;
    deliveryDurationMinutes = null;
    notifyListeners();
  }

  void setDeliveryLocation(double latitude, double longitude) {
    deliveryLatitude = latitude;
    deliveryLongitude = longitude;
    clearDeliveryQuote();
  }

  int get itemCount =>
      items.fold<int>(0, (total, item) => total + item.quantity);

  num get subtotal =>
      items.fold<num>(0, (total, item) => total + item.subtotal);

  bool get isEmpty => items.isEmpty;

  bool canAddFrom(String id) => businessId == null || businessId == id;

  bool addProduct({
    required String newBusinessId,
    required String newBusinessName,
    required String productId,
    required String name,
    required num unitPrice,
    String? imageUrl,
  }) {
    if (!canAddFrom(newBusinessId)) return false;

    if (businessId == null) {
      businessId = newBusinessId;
      businessName = newBusinessName;
    }

    final index = items.indexWhere((item) => item.productId == productId);

    if (index >= 0) {
      if (items[index].quantity >= 99) return false;
      items[index].quantity++;
    } else {
      items.add(
        CartItem(
          productId: productId,
          name: name,
          unitPrice: unitPrice,
          imageUrl: imageUrl,
        ),
      );
    }

    clearDeliveryQuote();
    return true;
  }

  void increase(String productId) {
    final index = items.indexWhere((item) => item.productId == productId);
    if (index < 0 || items[index].quantity >= 99) return;

    items[index].quantity++;
    clearDeliveryQuote();
  }

  void decrease(String productId) {
    final index = items.indexWhere((item) => item.productId == productId);
    if (index < 0) return;

    if (items[index].quantity <= 1) {
      items.removeAt(index);
    } else {
      items[index].quantity--;
    }

    if (items.isEmpty) {
      businessId = null;
      businessName = null;
    }

    clearDeliveryQuote();
  }

  void remove(String productId) {
    items.removeWhere((item) => item.productId == productId);

    if (items.isEmpty) {
      businessId = null;
      businessName = null;
    }

    clearDeliveryQuote();
  }

  void clear() {
    items.clear();
    businessId = null;
    businessName = null;
    deliveryLatitude = null;
    deliveryLongitude = null;
    deliveryQuoteId = null;
    deliveryFee = null;
    deliveryDistanceKm = null;
    deliveryDurationMinutes = null;
    notifyListeners();
  }

  List<Map<String, dynamic>> get orderItems => items
      .map((item) => {'product_id': item.productId, 'quantity': item.quantity})
      .toList();
}
