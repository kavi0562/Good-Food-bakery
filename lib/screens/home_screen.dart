import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/food_card.dart';
import '../services/cart_service.dart';
import '../services/location_service.dart';
import '../constants/locations.dart';
import '../screens/place_selection_screen.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';
import 'my_orders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String searchText = "";
  bool showVegOnly = false;
  String selectedCategory = "All";

  // backery-specific categories
  final List<Map<String, dynamic>> categories = [
    {"name": "All", "icon": "🍽️"},
    {"name": "Pizza", "icon": "🍕"},
    {"name": "Pastry", "icon": "🍰"},
    {"name": "French Fries", "icon": "🍟"},
    {"name": "Maggie", "icon": "🍜"},
    {"name": "Puffs", "icon": "🥐"},
    {"name": "Sandwich", "icon": "🥪"},
    {"name": "Drinks", "icon": "🥤"},
  ];

  final List<String> banners = [
    "https://images.unsplash.com/photo-1562967914-608f82629710?w=600&auto=format&fit=crop&q=60",
    "https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=600&auto=format&fit=crop&q=60",
    "https://images.unsplash.com/photo-1495147466023-ac5c588e2e94?w=600&auto=format&fit=crop&q=60",
  ];

  void _changeLocation() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PlaceSelectionScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final location = LocationService.selectedLocation ?? AppLocations.jbiet;

    return Scaffold(
      backgroundColor: const Color(0xfff8f9fa),
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // CUSTOM APP BAR
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lunch_dining, color: Colors.orange.shade700, size: 28),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Good Food bakery",
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            GestureDetector(
                              onTap: _changeLocation,
                              child: Row(
                                children: [
                                  Text(
                                    AppLocations.icon(location),
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    AppLocations.displayName(location),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.orange.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Icon(Icons.keyboard_arrow_down,
                                      size: 18, color: Colors.orange.shade700),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const MyOrdersScreen(),
                          ),
                        );
                      },
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.orange.shade100,
                        child: const Icon(Icons.shopping_bag, color: Colors.orange),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CartScreen(),
                          ),
                        );
                      },
                      child: ValueListenableBuilder<int>(
                        valueListenable: CartService.cartItemCount,
                        builder: (context, count, child) {
                          return Stack(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: Colors.orange.shade100,
                                child: const Icon(Icons.shopping_cart, color: Colors.orange),
                              ),
                              if (count > 0)
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    constraints: const BoxConstraints(
                                      minWidth: 20,
                                      minHeight: 20,
                                    ),
                                    child: Text(
                                      count.toString(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ProfileScreen(),
                          ),
                        );
                      },
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.orange.shade100,
                        child: const Icon(Icons.person, color: Colors.orange),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // SEARCH BAR
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withAlpha(20),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: TextField(
                    onChanged: (value) {
                      setState(() {
                        searchText = value.toLowerCase();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: "Search for 'Pastry' or 'Cake'...",
                      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                      prefixIcon: const Icon(Icons.search, color: Colors.orange),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
            ),

            // BANNERS CAROUSEL
            SliverToBoxAdapter(
              child: SizedBox(
                height: 160,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: banners.length,
                  itemBuilder: (context, index) {
                    return Container(
                      width: 280,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        image: DecorationImage(
                          image: NetworkImage(banners[index]),
                          fit: BoxFit.cover,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(20),
                            blurRadius: 6,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withAlpha(150),
                            ],
                          ),
                        ),
                        alignment: Alignment.bottomLeft,
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          index == 0 ? "Most Ordered Items\nTaste the Magic!" : index == 1 ? "Famous Items\nTry our Specials!" : "Fresh & Delicious\nBaked with Love",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // CATEGORIES
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "Explore our menu",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 100,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        itemCount: categories.length,
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          final isSelected = selectedCategory == category["name"];
                          
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedCategory = category["name"] as String;
                              });
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                              child: Column(
                                children: [
                                  Container(
                                    width: 65,
                                    height: 65,
                                    decoration: BoxDecoration(
                                      color: isSelected ? Colors.orange.shade100 : Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected ? Colors.orange : Colors.grey.shade200,
                                        width: 2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.grey.withAlpha(15),
                                          blurRadius: 5,
                                          offset: const Offset(0, 3),
                                        )
                                      ],
                                    ),
                                    child: Center(
                                      child: Text(
                                        category["icon"] as String,
                                        style: const TextStyle(fontSize: 30),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    category["name"] as String,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                      color: isSelected ? Colors.orange.shade700 : Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // FILTERS (VEG/NON-VEG)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          showVegOnly = !showVegOnly;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: showVegOnly ? Colors.green.shade50 : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: showVegOnly ? Colors.green : Colors.grey.shade300,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.circle, color: Colors.green, size: 10),
                            const SizedBox(width: 6),
                            Text(
                              "Veg Only",
                              style: TextStyle(
                                color: showVegOnly ? Colors.green.shade700 : Colors.black87,
                                fontWeight: showVegOnly ? FontWeight.bold : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // FOOD GRID
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("foods")
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                    child: Center(child: Text("Error: ${snapshot.error}")),
                  );
                }

                if (!snapshot.hasData) {
                  return const SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator(color: Colors.orange)),
                  );
                }

                final foods = snapshot.data!.docs;

                if (foods.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                        child: Text(
                          "No Foods Available 🍕",
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  );
                }

                // FILTER LOGIC
                final filteredFoods = foods.where((food) {
                  final data = food.data() as Map<String, dynamic>;
                  final name = (data["name"] ?? "").toString().toLowerCase();

                  // ── Location filter ──
                  // Show food if it matches the selected location,
                  // OR if it has no location field (legacy data without location).
                  final foodLocation = AppLocations.normalize(data["location"] as String?);
                  final normalizedLocation = AppLocations.normalize(location);
                  if (foodLocation.isNotEmpty && foodLocation != normalizedLocation) {
                    return false;
                  }

                  // Search filter
                  final matchesSearch = name.contains(searchText);
                  
                  // Veg filter
                  final isVeg = data["isVeg"] ?? false;
                  if (showVegOnly && !isVeg) return false;

                  // Category filter
                  if (selectedCategory != "All") {
                    String catLower = selectedCategory.toLowerCase();
                    
                    // Simple plural/formatting rules for more robust matching
                    if (catLower == "puffs") catLower = "puff";
                    if (catLower == "french fries") catLower = "fries";
                    
                    bool matchesCategory = false;
                    
                    if (catLower == "drinks") {
                      // Custom logic for drinks to include mocktails, goli soda, and generic drinks
                      matchesCategory = name.contains("drink") || 
                                        name.contains("soda") || 
                                        name.contains("mocktail") ||
                                        name.contains("beverage") ||
                                        name.contains("goli") ||
                                        name.contains("juice");
                    } else {
                      matchesCategory = name.contains(catLower) || name.contains(selectedCategory.toLowerCase());
                    }
                    
                    if (!matchesCategory) return false;
                  }

                  return matchesSearch;
                }).toList();

                if (filteredFoods.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                        child: Text(
                          "No items found for this category.",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.72,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final food = filteredFoods[index];
                        final data = food.data() as Map<String, dynamic>;

                        return FoodCard(
                          name: data["name"] ?? "Unknown",
                          price: data["price"] is int ? data["price"] : (int.tryParse(data["price"].toString()) ?? 0),
                          image: data["image"] ?? "",
                          isVeg: data["isVeg"] ?? false,
                          inStock: data["inStock"] ?? true,
                        );
                      },
                      childCount: filteredFoods.length,
                    ),
                  ),
                );
              },
            ),
            
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
      
    );
  }
}