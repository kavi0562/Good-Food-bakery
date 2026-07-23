import 'package:flutter/material.dart';
import '../constants/locations.dart';
import '../services/location_service.dart';
import '../services/order_acceptance_service.dart';
import '../admin/admin_screen.dart';
import 'home_screen.dart';

class PlaceSelectionScreen extends StatefulWidget {
  final bool isAdmin;
  /// When true, this screen is shown directly inside a PlaceGate (no navigator).
  /// Setting the location via LocationService will auto-swap the widget tree.
  /// When false, the screen was pushed via Navigator and needs pushReplacement.
  final bool embedded;

  const PlaceSelectionScreen({
    super.key,
    this.isAdmin = false,
    this.embedded = false,
  });

  @override
  State<PlaceSelectionScreen> createState() => _PlaceSelectionScreenState();
}

class _PlaceSelectionScreenState extends State<PlaceSelectionScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  String? _selectingId;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  String _formatTime12Hr(String timeStr) {
    try {
      final parts = timeStr.split(':');
      if (parts.length != 2) return timeStr;
      final hour = int.parse(parts[0].trim());
      final minute = int.parse(parts[1].trim());
      final period = hour >= 12 ? 'PM' : 'AM';
      final hr12 = hour % 12 == 0 ? 12 : hour % 12;
      final minStr = minute.toString().padLeft(2, '0');
      return '$hr12:$minStr $period';
    } catch (_) {
      return timeStr;
    }
  }

  Future<void> _selectPlace(String locationId) async {
    setState(() => _selectingId = locationId);

    if (!widget.isAdmin) {
      try {
        final settings = await OrderAcceptanceService.getSettings();
        final isOpen = OrderAcceptanceService.isOrdersOpen(settings);
        if (!isOpen && mounted) {
          final startTime = settings?['startTime'] as String? ?? '10:30';
          final endTime = settings?['endTime'] as String? ?? '16:30';
          final formattedStart = _formatTime12Hr(startTime);
          final formattedEnd = _formatTime12Hr(endTime);
          final alertMessage = "Orders are not accepting right now. Accepted from $formattedStart to $formattedEnd.";

          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
                  SizedBox(width: 8),
                  Text(
                    "Notice",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              content: Text(
                alertMessage,
                style: const TextStyle(fontSize: 15),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "OK",
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
      } catch (e) {
        debugPrint("Error checking order status: $e");
      }
    }

    await LocationService.setLocation(locationId);
    if (!mounted) return;

    if (widget.embedded) {
      // PlaceGate's ValueListenableBuilder will automatically rebuild and
      // show the correct child (HomeScreen / AdminScreen). No navigation needed.
      return;
    }

    // Screen was pushed via Navigator (e.g. "Change Location" button).
    // Replace it with the appropriate destination.
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, a1, a2) =>
            widget.isAdmin ? const AdminScreen() : const HomeScreen(),
        transitionsBuilder: (_, animation, a3, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFF8C00),
              Color(0xFFFF6B00),
              Color(0xFFFF4500),
            ],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SlideTransition(
              position: _slideAnim,
              child: Column(
                children: [
                  const SizedBox(height: 36),

                  // ── HEADER ──
                  _buildHeader(),

                  const SizedBox(height: 36),

                  // ── CARDS AREA ──
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(36),
                          topRight: Radius.circular(36),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              widget.isAdmin
                                  ? 'Select Location to Manage'
                                  : 'Where do you want to order from?',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Each canteen has its own menu & orders',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade500,
                              ),
                            ),
                            const SizedBox(height: 32),

                            // ── LOCATION CARDS ──
                            _LocationCard(
                              locationId: AppLocations.jbiet,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF1E3A5F), Color(0xFF2980B9)],
                              ),
                              isLoading: _selectingId == AppLocations.jbiet,
                              onTap: () => _selectPlace(AppLocations.jbiet),
                            ),

                            const Spacer(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.lock_outline,
                                    size: 14, color: Colors.grey.shade400),
                                const SizedBox(width: 4),
                                Text(
                                  'Orders & menus are separate per location',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(40),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withAlpha(80), width: 1.5),
          ),
          child: const Center(
            child: Text('🍞', style: TextStyle(fontSize: 40)),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Good Food bakery',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Fresh food, delivered to your canteen',
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withAlpha(200),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// LOCATION CARD
// ─────────────────────────────────────────────
class _LocationCard extends StatefulWidget {
  final String locationId;
  final LinearGradient gradient;
  final bool isLoading;
  final VoidCallback onTap;

  const _LocationCard({
    required this.locationId,
    required this.gradient,
    required this.isLoading,
    required this.onTap,
  });

  @override
  State<_LocationCard> createState() => _LocationCardState();
}

class _LocationCardState extends State<_LocationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleCtrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      lowerBound: 0.97,
      upperBound: 1.0,
      value: 1.0,
    );
    _scaleAnim = _scaleCtrl;
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnim,
      child: GestureDetector(
        onTapDown: (_) => _scaleCtrl.reverse(),
        onTapUp: (_) {
          _scaleCtrl.forward();
          widget.onTap();
        },
        onTapCancel: () => _scaleCtrl.forward(),
        child: Container(
          height: 120,
          decoration: BoxDecoration(
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: widget.gradient.colors.first.withAlpha(100),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                // Decorative circle
                Positioned(
                  right: -20,
                  top: -20,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withAlpha(15),
                    ),
                  ),
                ),
                Positioned(
                  right: 30,
                  bottom: -30,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withAlpha(10),
                    ),
                  ),
                ),
                // Content
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 20),
                  child: Row(
                    children: [
                      // Icon box
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(30),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: Colors.white.withAlpha(60), width: 1.5),
                        ),
                        child: Center(
                          child: Text(
                            AppLocations.icon(widget.locationId),
                            style: const TextStyle(fontSize: 36),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              AppLocations.displayName(widget.locationId),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppLocations.subtitle(widget.locationId),
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withAlpha(180),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.isLoading)
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      else
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(30),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
