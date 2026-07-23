import 'package:flutter/foundation.dart';
import '../models/cart_model.dart'; // Reusing CartModel for simplicity

class FavouriteService {
  static List<CartModel> favouriteItems = [];
  // Use a notifier if we want to update the UI globally, but for now just static list is fine.

  static bool isFavourite(String itemName) {
    return favouriteItems.any((item) => item.name == itemName);
  }

  static void toggleFavourite(CartModel item) {
    if (isFavourite(item.name)) {
      favouriteItems.removeWhere((element) => element.name == item.name);
    } else {
      favouriteItems.add(item);
    }
  }

  static void clearFavourites() {
    favouriteItems.clear();
  }
}
