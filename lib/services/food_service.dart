import 'package:cloud_firestore/cloud_firestore.dart';

class FoodService {

  static final FirebaseFirestore
      _firestore =
      FirebaseFirestore.instance;

  static Future<void> addFood({
    required String name,
    required String image,
    required String category,
    required int price,
    required bool isVeg,
    required String location,
    bool inStock = true,
  }) async {

    await _firestore
        .collection("foods")
        .add({
      "name": name,
      "image": image,
      "category": category,
      "price": price,
      "isVeg": isVeg,
      "inStock": inStock,
      "location": location,
    });
  }

  static Future<void> deleteFood(
      String id) async {

    await _firestore
        .collection("foods")
        .doc(id)
        .delete();
  }

  static Future<void> updateFood({
    required String id,
    required String name,
    required String image,
    required String category,
    required int price,
    required bool isVeg,
    required bool inStock,
    required String location,
  }) async {

    await _firestore
        .collection("foods")
        .doc(id)
        .update({
      "name": name,
      "image": image,
      "category": category,
      "price": price,
      "isVeg": isVeg,
      "inStock": inStock,
      "location": location,
    });
  }
}