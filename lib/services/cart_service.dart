import 'package:flutter/foundation.dart';
import '../models/cart_model.dart';

class CartService {
  static List<CartModel> cartItems = [];
  static ValueNotifier<int> cartItemCount = ValueNotifier<int>(0);

  static void _updateCount() {
    int count = 0;
    for (var item in cartItems) {
      count += item.quantity;
    }
    cartItemCount.value = count;
  }

  static void addToCart(CartModel item) {
    int existingIndex = cartItems.indexWhere(
      (cartItem) => cartItem.name == item.name,
    );

    if (existingIndex != -1) {
      cartItems[existingIndex].quantity += item.quantity;
    } else {
      cartItems.add(item);
    }
    _updateCount();
  }

  static void increaseQuantity(int index) {
    cartItems[index].quantity++;
    _updateCount();
  }

  static void decreaseQuantity(int index) {
    if (cartItems[index].quantity > 1) {
      cartItems[index].quantity--;
    } else {
      cartItems.removeAt(index);
    }
    _updateCount();
  }

  static void removeItem(int index) {
    cartItems.removeAt(index);
    _updateCount();
  }

  static int getTotalPrice() {
    int total = 0;

    for (var item in cartItems) {
      total += item.price * item.quantity;
    }

    return total;
  }

  static void clearCart() {
    cartItems.clear();
    _updateCount();
  }
}
