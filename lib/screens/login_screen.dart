import 'package:flutter/material.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../admin/admin_screen.dart';
import '../widgets/place_gate.dart';
import '../services/notification_service.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() =>
      _LoginScreenState();
}

class _LoginScreenState
    extends State<LoginScreen> {
  final emailController =
      TextEditingController();

  final passwordController =
      TextEditingController();

  bool isLogin = true;

  // ADMIN EMAILS
  final List<String> adminEmails = [
    "ram.kasoju@gmail.com",
    
  ];
      

  Future<void> emailAuth() async {
    try {
      UserCredential userCredential;

      if (isLogin) {
        userCredential =
            await FirebaseAuth.instance
                .signInWithEmailAndPassword(
          email:
              emailController.text.trim(),
          password:
              passwordController.text.trim(),
        );
      } else {
        userCredential =
            await FirebaseAuth.instance
                .createUserWithEmailAndPassword(
          email:
              emailController.text.trim(),
          password:
              passwordController.text.trim(),
        );
      }

      navigateUser(
        userCredential.user?.email ?? "",
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
          ),
        ),
      );
    }
  }

  Future<void> googleLogin() async {
    try {
      final GoogleSignInAccount?
          googleUser =
          await GoogleSignIn().signIn();

      if (googleUser == null) return;

      final googleAuth =
          await googleUser.authentication;

      final credential =
          GoogleAuthProvider.credential(
        accessToken:
            googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential =
          await FirebaseAuth.instance
              .signInWithCredential(
        credential,
      );

      navigateUser(
        userCredential.user?.email ?? "",
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
          ),
        ),
      );
    }
  }

 void navigateUser(String email) async {
  // Sync Notifications
  await NotificationService.initialize();

  String userEmail =
      email.trim().toLowerCase();

  // debugPrint("LOGIN EMAIL: $userEmail");

  if (!mounted) return;

  if (NotificationService.adminEmails.contains(userEmail)) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const PlaceGate(
          isAdmin: true,
          child: AdminScreen(),
        ),
      ),
    );
  } else {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const PlaceGate(
          child: HomeScreen(),
        ),
      ),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xfff5f5f5),

      body: SingleChildScrollView(
        child: Padding(
          padding:
              const EdgeInsets.all(20),

          child: Column(
            children: [
              const SizedBox(height: 100),

              const Icon(
                Icons.fastfood,
                size: 120,
                color: Colors.orange,
              ),

              const SizedBox(height: 20),

              const Text(
                "Good Food bakery",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                isLogin
                    ? "Login to continue"
                    : "Create account",

                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.grey,
                ),
              ),

              const SizedBox(height: 50),

              TextField(
                controller:
                    emailController,

                decoration:
                    InputDecoration(
                  hintText: "Email",

                  filled: true,
                  fillColor: Colors.white,

                  prefixIcon:
                      const Icon(Icons.email),

                  border:
                      OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(
                            15),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              TextField(
                controller:
                    passwordController,

                obscureText: true,

                decoration:
                    InputDecoration(
                  hintText: "Password",

                  filled: true,
                  fillColor: Colors.white,

                  prefixIcon:
                      const Icon(Icons.lock),

                  border:
                      OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(
                            15),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,

                child: ElevatedButton(
                  onPressed: emailAuth,

                  style:
                      ElevatedButton
                          .styleFrom(
                    backgroundColor:
                        Colors.orange,

                    padding:
                        const EdgeInsets.all(
                            15),

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                              15),
                    ),
                  ),

                  child: Text(
                    isLogin
                        ? "Login"
                        : "Signup",

                    style:
                        const TextStyle(
                      fontSize: 20,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Row(
                children: const [
                  Expanded(child: Divider()),
                  Padding(
                    padding:
                        EdgeInsets.symmetric(
                            horizontal: 10),
                    child: Text("OR"),
                  ),
                  Expanded(child: Divider()),
                ],
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,

                child: ElevatedButton.icon(
                  onPressed: googleLogin,

                  style:
                      ElevatedButton
                          .styleFrom(
                    backgroundColor:
                        Colors.white,

                    foregroundColor:
                        Colors.black,

                    padding:
                        const EdgeInsets.all(
                            15),

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                              15),
                    ),
                  ),

                  icon: Image.network(
                    "https://cdn-icons-png.flaticon.com/512/300/300221.png",
                    height: 28,
                  ),

                  label: const Text(
                    "Sign in with Google",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              TextButton(
                onPressed: () {
                  setState(() {
                    isLogin = !isLogin;
                  });
                },

                child: Text(
                  isLogin
                      ? "Create Account"
                      : "Already have account?",
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}