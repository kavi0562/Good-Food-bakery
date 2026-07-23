import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/food_model.dart';

class ApiService {
  static const String baseUrl = 'https://api.example.com';

  // Get all food items
  static Future<List<FoodModel>> getFoodItems() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/foods'));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data
            .map((item) {
              final map = item as Map<String, dynamic>;
              return FoodModel.fromJson(
                map['id']?.toString() ?? '',
                map,
              );
            })
            .toList();
      } else {
        throw Exception('Failed to load food items');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // Get single food item by ID
  static Future<FoodModel> getFoodItem(String id) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/foods/$id'));

      if (response.statusCode == 200) {
        final map = jsonDecode(response.body) as Map<String, dynamic>;
        return FoodModel.fromJson(id, map);
      } else {
        throw Exception('Failed to load food item');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // Create order
  static Future<Map<String, dynamic>> createOrder(
    List<Map<String, dynamic>> items,
    double totalPrice,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/orders'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'items': items,
          'totalPrice': totalPrice,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Failed to create order');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // Process payment
  static Future<Map<String, dynamic>> processPayment(
    String orderId,
    double amount,
    String paymentMethod,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/payments'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'orderId': orderId,
          'amount': amount,
          'paymentMethod': paymentMethod,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Payment failed');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // User login
  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Login failed');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // User registration
  static Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Registration failed');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }
}
