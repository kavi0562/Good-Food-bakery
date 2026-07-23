import 'package:flutter/material.dart';

import '../screens/place_selection_screen.dart';
import '../services/location_service.dart';

class PlaceGate extends StatelessWidget {
  final Widget child;
  final bool isAdmin;

  const PlaceGate({
    super.key,
    required this.child,
    this.isAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: LocationService.selectedLocationNotifier,
      builder: (context, location, _) {
        if (!LocationService.hasSelectedLocation) {
          return PlaceSelectionScreen(isAdmin: isAdmin, embedded: true);
        }
        return child;
      },
    );
  }
}
