import 'package:flutter/foundation.dart';

import '../constants/locations.dart';
import 'cart_service.dart';

class LocationService {
  // Location is stored only in-memory (per app session).
  // Every time the app launches, location is null → PlaceGate shows
  // PlaceSelectionScreen automatically.
  static String? _selectedLocation;
  static final ValueNotifier<String?> selectedLocationNotifier =
      ValueNotifier<String?>(null);

  static String? get selectedLocation => _selectedLocation;

  /// Called at app startup. Location is intentionally NOT loaded from
  /// storage — the user must pick JBIET or ARCHITECTURE every session.
  static Future<void> init() async {
    _selectedLocation = null;
    selectedLocationNotifier.value = null;
  }

  static Future<void> setLocation(String locationId) async {
    if (!AppLocations.all.contains(locationId)) return;

    if (_selectedLocation != null && _selectedLocation != locationId) {
      CartService.clearCart();
    }

    _selectedLocation = locationId;
    selectedLocationNotifier.value = locationId;
  }

  static Future<void> clearLocation() async {
    _selectedLocation = null;
    selectedLocationNotifier.value = null;
    CartService.clearCart();
  }

  static bool get hasSelectedLocation =>
      _selectedLocation != null && AppLocations.all.contains(_selectedLocation);
}
