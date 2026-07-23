class FoodModel {

  final String id;
  final String name;
  final int price;
  final String image;
  final String category;
  final bool isVeg;

  final String? description;

  FoodModel({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    required this.category,
    this.isVeg = false,
    this.description,
  });

  // CONVERT TO JSON
  Map<String, dynamic> toJson() {

    return {
      'name': name,
      'price': price,
      'image': image,
      'category': category,
      'isVeg': isVeg,
      'description': description,
    };
  }

  // CREATE FROM FIREBASE
  factory FoodModel.fromJson(
    String id,
    Map<String, dynamic> json,
  ) {

    return FoodModel(
      id: id,

      name:
          json['name'] ?? "",

      price:
          json['price'] ?? 0,

      image:
          json['image'] ?? "",

      category:
          json['category'] ??
              "Food",

      isVeg: json['isVeg'] ?? false,

      description:
          json['description'],
    );
  }
}