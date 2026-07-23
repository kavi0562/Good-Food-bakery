import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'admin/admin_screen.dart';
import 'services/notification_service.dart';
import 'services/location_service.dart';
import 'widgets/place_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // FIREBASE INIT
  await Firebase.initializeApp();

  // NOTIFICATION INIT
  await NotificationService.initialize();

  // LOCATION INIT
  await LocationService.init();

  runApp(
    const GoodFoodbackeryApp(),
  );
}

class GoodFoodbackeryApp extends StatelessWidget {
  const GoodFoodbackeryApp({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Good Food bakery',
      theme: ThemeData(
        primarySwatch: Colors.orange,
        scaffoldBackgroundColor: const Color(0xfff5f5f5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // If the snapshot has user data, then they are already logged in
        if (snapshot.hasData && snapshot.data != null) {
          final email = snapshot.data?.email ?? '';
          if (NotificationService.adminEmails.contains(email.trim().toLowerCase())) {
            return const PlaceGate(
              isAdmin: true,
              child: AdminScreen(),
            );
          } else {
            return const PlaceGate(
              child: HomeScreen(),
            );
          }
        }

        // If not logged in, show login screen
        return const LoginScreen();
      },
    );
  }
}
