import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../constants/locations.dart';
import '../services/food_service.dart';

class ManageFoodScreen extends StatefulWidget {
  final String location;

  const ManageFoodScreen({
    super.key,
    required this.location,
  });

  @override
  State<ManageFoodScreen> createState() =>
      _ManageFoodScreenState();
}

class _ManageFoodScreenState extends State<ManageFoodScreen> {
  bool _copying = false;

  void showFoodDialog(
    BuildContext context, {
    String? id,
    String? oldName,
    String? oldImage,
    String? oldCategory,
    int? oldPrice,
    bool oldIsVeg = false,
    bool oldInStock = true,
  }) {
    showDialog(
      context: context,
      builder: (context) {
        return _FoodFormDialog(
          id: id,
          oldName: oldName,
          oldImage: oldImage,
          oldCategory: oldCategory,
          oldPrice: oldPrice,
          oldIsVeg: oldIsVeg,
          oldInStock: oldInStock,
          location: widget.location,
        );
      },
    );
  }

  /// Copies all foods from [widget.location] to [targetLocation].
  Future<void> _copyFoodsTo(String targetLocation) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '📋 Copy to ${AppLocations.displayName(targetLocation)}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: Text(
          '${AppLocations.displayName(widget.location)} లో ఉన్న అన్ని food items '
          '${AppLocations.displayName(targetLocation)} కి copy అవుతాయి.\n\n'
          'Already ${AppLocations.displayName(targetLocation)} లో ఉన్న same name items '
          'skip అవుతాయి.\n\nContinue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Copy చేయి', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;
    setState(() => _copying = true);

    try {
      final db = FirebaseFirestore.instance;

      // Fetch source foods (current location + no-location legacy)
      final snapshot = await db.collection('foods').get();
      final sourceFoods = snapshot.docs.where((doc) {
        final loc = AppLocations.normalize(doc.data()['location'] as String?);
        return loc.isEmpty || loc == AppLocations.normalize(widget.location);
      }).toList();

      if (sourceFoods.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Copy చేయడానికి foods లేవు!'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Fetch existing names in target to avoid duplicates
      final targetSnapshot = await db
          .collection('foods')
          .where('location', isEqualTo: targetLocation)
          .get();
      final existingNames = targetSnapshot.docs
          .map((d) => ((d.data()['name'] as String?) ?? '').toLowerCase().trim())
          .toSet();

      final batch = db.batch();
      int copied = 0;
      int skipped = 0;

      for (final doc in sourceFoods) {
        final data = Map<String, dynamic>.from(doc.data());
        final name = ((data['name'] as String?) ?? '').toLowerCase().trim();

        if (existingNames.contains(name)) {
          skipped++;
          continue;
        }

        data['location'] = targetLocation;
        final newRef = db.collection('foods').doc();
        batch.set(newRef, data);
        copied++;
      }

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ $copied items copied to ${AppLocations.displayName(targetLocation)}'
              '${skipped > 0 ? ' ($skipped duplicates skipped)' : ''}!',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _copying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final otherLocation = AppLocations.all
        .firstWhere((l) => l != widget.location, orElse: () => '');

    return Scaffold(
      backgroundColor: const Color(0xfff5f5f5),
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: Text(
          "Manage Foods — ${AppLocations.displayName(widget.location)} 🍔",
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (otherLocation.isNotEmpty)
            _copying
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    ),
                  )
                : Tooltip(
                    message: 'Copy all to ${AppLocations.displayName(otherLocation)}',
                    child: IconButton(
                      icon: const Icon(Icons.copy_all, color: Colors.white),
                      onPressed: () => _copyFoodsTo(otherLocation),
                    ),
                  ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orange,
        onPressed: () {
          showFoodDialog(context);
        },
        child: const Icon(
          Icons.add,
          color: Colors.white,
        ),
      ),
      body: StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection("foods")
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final allFoods = snapshot.data!.docs;

          // Show foods that match this location OR have no location set (legacy)
          final foods = allFoods.where((doc) {
            final data = doc.data();
            final loc = AppLocations.normalize(data['location'] as String?);
            return loc.isEmpty || loc == AppLocations.normalize(widget.location);
          }).toList();

          // Count foods without location (need migration)
          final noLocationCount = allFoods.where((doc) {
            final data = doc.data();
            final loc = AppLocations.normalize(data['location'] as String?);
            return loc.isEmpty;
          }).length;

          if (foods.isEmpty && noLocationCount == 0) {
            return const Center(
              child: Text(
                "No Foods Added 🍕",
              ),
            );
          }

          return Column(
            children: [
              // ── MIGRATION BANNER ──
              if (noLocationCount > 0)
                _MigrateBanner(
                  count: noLocationCount,
                  targetLocation: widget.location,
                ),
              // ── FOOD LIST ──
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(15),
                  itemCount: foods.length,
                  itemBuilder: (context, index) {
                    final food = foods[index];

                    return Card(
                      elevation: 5,
                      margin: const EdgeInsets.only(bottom: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.grey.shade200,
                          child: ClipOval(
                            child: Image.network(
                              food["image"],
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(
                                  Icons.fastfood,
                                  color: Colors.orange,
                                );
                              },
                            ),
                          ),
                        ),
                        title: Text(
                          food["name"],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          "${food["category"]} • ₹${food["price"]}",
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () {
                                showFoodDialog(
                                  context,
                                  id: food.id,
                                  oldName: food["name"],
                                  oldImage: food["image"],
                                  oldCategory: food["category"],
                                  oldPrice: food["price"],
                                  oldIsVeg: food.data().containsKey("isVeg") == true ? food["isVeg"] : false,
                                  oldInStock: food.data().containsKey("inStock") == true ? food["inStock"] : true,
                                );
                              },
                              icon: const Icon(
                                Icons.edit,
                                color: Colors.orange,
                              ),
                            ),
                            IconButton(
                              onPressed: () async {
                                await FoodService.deleteFood(
                                  food.id,
                                );
                              },
                              icon: const Icon(
                                Icons.delete,
                                color: Colors.red,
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
          );
        },
      ),
    );
  }
}
// ─────────────────────────────────────────────
// MIGRATE BANNER
// ─────────────────────────────────────────────
class _MigrateBanner extends StatefulWidget {
  final int count;
  final String targetLocation;

  const _MigrateBanner({required this.count, required this.targetLocation});

  @override
  State<_MigrateBanner> createState() => _MigrateBannerState();
}

class _MigrateBannerState extends State<_MigrateBanner> {
  bool _loading = false;

  Future<void> _migrate() async {
    setState(() => _loading = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('foods')
          .get();

      final batch = FirebaseFirestore.instance.batch();
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final loc = data['location'] as String?;
        if (loc == null || loc.isEmpty) {
          batch.update(doc.reference, {'location': widget.targetLocation});
        }
      }
      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ ${widget.count} foods updated to ${widget.targetLocation.toUpperCase()}!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Row(
        children: [
          const Text('⚠️', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${widget.count} foods have no location. Tap to assign them to ${widget.targetLocation.toUpperCase()}.',
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ),
          const SizedBox(width: 8),
          _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.orange),
                )
              : TextButton(
                  onPressed: _migrate,
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Fix Now',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
        ],
      ),
    );
  }
}

// NEW FORM DIALOG WITH IMAGE PREVIEW
class _FoodFormDialog extends StatefulWidget {
  final String? id;
  final String? oldName;
  final String? oldImage;
  final String? oldCategory;
  final int? oldPrice;
  final bool oldIsVeg;
  final bool oldInStock;
  final String location;

  const _FoodFormDialog({
    this.id,
    this.oldName,
    this.oldImage,
    this.oldCategory,
    this.oldPrice,
    this.oldIsVeg = false,
    this.oldInStock = true,
    required this.location,
  });

  @override
  State<_FoodFormDialog> createState() =>
      _FoodFormDialogState();
}

class _FoodFormDialogState extends State<_FoodFormDialog> {
  late TextEditingController nameController;
  late TextEditingController imageController;
  late TextEditingController categoryController;
  late TextEditingController priceController;
  late bool isVeg;
  late bool inStock;

  @override
  void initState() {
    super.initState();
    nameController =
        TextEditingController(text: widget.oldName ?? "");
    imageController =
        TextEditingController(text: widget.oldImage ?? "");
    categoryController =
        TextEditingController(text: widget.oldCategory ?? "");
    priceController = TextEditingController(
        text: widget.oldPrice?.toString() ?? "");
    isVeg = widget.oldIsVeg;
    inStock = widget.oldInStock;
  }

  @override
  void dispose() {
    nameController.dispose();
    imageController.dispose();
    categoryController.dispose();
    priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.id == null ? "Add Food 🍔" : "Edit Food ✏️",
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // IMAGE PREVIEW
            Container(
              width: double.infinity,
              height: 200,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.grey.shade400,
                ),
              ),
              child: imageController.text.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        imageController.text,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (context, error, stackTrace) {
                          return Center(
                            child: Column(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.broken_image,
                                  color: Colors.red,
                                  size: 50,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  "Invalid Image URL ❌",
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Check if URL is correct",
                                  style: TextStyle(
                                    color: Colors.red.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                        loadingBuilder: (context, child,
                            loadingProgress) {
                          if (loadingProgress == null) {
                            return child;
                          }
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress
                                      .expectedTotalBytes !=
                                  null
                                  ? loadingProgress
                                          .cumulativeBytesLoaded /
                                      loadingProgress
                                          .expectedTotalBytes!
                                  : null,
                            ),
                          );
                        },
                      ),
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.image_not_supported,
                            color: Colors.grey,
                            size: 50,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "No Image URL",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 20),
            // FORM FIELDS
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                hintText: "Food Name",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: imageController,
              onChanged: (value) {
                setState(() {});
              },
              decoration: InputDecoration(
                hintText: "Image URL",
                border: const OutlineInputBorder(),
                helperText: "Paste direct image link",
                helperStyle: TextStyle(color: Colors.grey.shade600),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: categoryController,
              decoration: const InputDecoration(
                hintText: "Category",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: "Price",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            // VEG TOGGLE
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isVeg ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isVeg ? Colors.green : Colors.red,
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isVeg ? "🥬 Vegetarian" : "🍗 Non-Vegetarian",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isVeg ? Colors.green : Colors.red,
                    ),
                  ),
                  Switch(
                    value: isVeg,
                    onChanged: (value) {
                      setState(() {
                        isVeg = value;
                      });
                    },
                    activeThumbColor: Colors.green,
                    inactiveThumbColor: Colors.red,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            // STOCK TOGGLE
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: inStock ? Colors.orange.shade50 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: inStock ? Colors.orange : Colors.grey,
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    inStock ? "✅ In Stock" : "❌ Out of Stock",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: inStock ? Colors.orange : Colors.grey,
                    ),
                  ),
                  Switch(
                    value: inStock,
                    onChanged: (value) {
                      setState(() {
                        inStock = value;
                      });
                    },
                    activeThumbColor: Colors.orange,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
          ),
          onPressed: () async {
            if (nameController.text.isEmpty ||
                imageController.text.isEmpty ||
                categoryController.text.isEmpty ||
                priceController.text.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Please fill all fields"),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }

            try {
              if (widget.id == null) {
                await FoodService.addFood(
                  name: nameController.text,
                  image: imageController.text,
                  category: categoryController.text,
                  price: int.parse(priceController.text),
                  isVeg: isVeg,
                  inStock: inStock,
                  location: widget.location,
                );
              } else {
                await FoodService.updateFood(
                  id: widget.id!,
                  name: nameController.text,
                  image: imageController.text,
                  category: categoryController.text,
                  price: int.parse(priceController.text),
                  isVeg: isVeg,
                  inStock: inStock,
                  location: widget.location,
                );
              }

              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(widget.id == null
                        ? "Food added successfully ✅"
                        : "Food updated successfully ✅"),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Error: ${e.toString()}"),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          },
          child: Text(
            widget.id == null ? "Add" : "Update",
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}