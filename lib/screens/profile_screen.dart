import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/notification_service.dart';
import 'my_orders_screen.dart';
import 'favourites_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xfff8f9fa),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "My Profile",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 10),
            
            // PROFILE HEADER CARD
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withAlpha(20),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
                border: Border.all(color: Colors.orange.shade100, width: 2),
              ),
              child: Row(
                children: [
                  Hero(
                    tag: 'profileAvatar',
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.orange.shade300, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withAlpha(40),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: Colors.orange.shade50,
                        backgroundImage: user?.photoURL != null
                            ? NetworkImage(user!.photoURL!)
                            : null,
                        child: user?.photoURL == null
                            ? Icon(Icons.person, size: 45, color: Colors.orange.shade400)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? "Good Food User",
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            user?.email ?? "No Email Linked",
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // SETTINGS GROUPS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle("Account Settings"),
                  _buildSettingsGroup(
                    children: [
                      _buildProfileTile(
                        context: context,
                        icon: Icons.person_outline,
                        iconColor: Colors.blue,
                        title: "Edit Profile",
                        isTop: true,
                      ),
                      const Divider(height: 1, indent: 60),
                      _buildProfileTile(
                        context: context,
                        icon: Icons.shopping_bag_outlined,
                        iconColor: Colors.green,
                        title: "My Orders",
                      ),
                      const Divider(height: 1, indent: 60),
                      _buildProfileTile(
                        context: context,
                        icon: Icons.favorite_outline,
                        iconColor: Colors.red,
                        title: "Favourite Items",
                        isBottom: true,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  
                  _buildSectionTitle("Preferences & Support"),
                  _buildSettingsGroup(
                    children: [
                      _buildProfileTile(
                        context: context,
                        icon: Icons.settings_outlined,
                        iconColor: Colors.purple,
                        title: "Settings",
                        isTop: true,
                      ),
                      const Divider(height: 1, indent: 60),
                      _buildProfileTile(
                        context: context,
                        icon: Icons.help_outline,
                        iconColor: Colors.orange,
                        title: "Help & Support",
                        isBottom: true,
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // LOGOUT BUTTON
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _handleAction(context, "Logout"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade50,
                        foregroundColor: Colors.red.shade700,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: Colors.red.shade200, width: 1.5),
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text(
                        "Logout Securely",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: Colors.grey.shade600,
          fontWeight: FontWeight.bold,
          fontSize: 13,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingsGroup({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildProfileTile({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    bool isTop = false,
    bool isBottom = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(isTop ? 20 : 0),
          bottom: Radius.circular(isBottom ? 20 : 0),
        ),
        onTap: () => _handleAction(context, title),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  void _handleAction(BuildContext context, String title) {
    if (title == "Edit Profile") {
      TextEditingController nameController = TextEditingController();
      _showCustomDialog(
        context: context,
        title: "Edit Profile",
        icon: Icons.edit_note,
        iconColor: Colors.blue,
        content: TextField(
          controller: nameController,
          decoration: InputDecoration(
            hintText: "Enter New Name",
            filled: true,
            fillColor: Colors.grey.shade100,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        actionText: "Save Changes",
        onAction: () async {
          final newName = nameController.text.trim();
          if (newName.isEmpty) return;
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            await user.updateDisplayName(newName);
            final email = user.email?.trim().toLowerCase() ?? "";
            final isColorAdmin = NotificationService.adminEmails.contains(email);
            final collection = isColorAdmin ? "admins" : "users";
            await FirebaseFirestore.instance
                .collection(collection)
                .doc(user.uid)
                .update({
              "name": newName,
            }).catchError((_) {});
          }
          if (!context.mounted) return;
          Navigator.pop(context);
          _showSnackBar(context, "Profile Updated Successfully ✅", Colors.green);
        },
      );
    } else if (title == "My Orders") {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const MyOrdersScreen()),
      );
    } else if (title == "Favourite Items") {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const FavouritesScreen()),
      );
    } else if (title == "Settings") {
      _showCustomDialog(
        context: context,
        title: "Preferences",
        icon: Icons.settings,
        iconColor: Colors.purple,
        content: Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: ListTile(
            leading: const Icon(Icons.dark_mode_outlined, color: Colors.black87),
            title: const Text("Dark Mode", style: TextStyle(fontWeight: FontWeight.w600)),
            trailing: Switch(
              value: false,
              activeColor: Colors.orange,
              onChanged: (value) {},
            ),
          ),
        ),
        actionText: "Close",
        onAction: () => Navigator.pop(context),
      );
    } else if (title == "Help & Support") {
      _showCustomDialog(
        context: context,
        title: "Help & Support",
        icon: Icons.support_agent_rounded,
        iconColor: Colors.orange,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildContactRow(Icons.phone_in_talk, "8801040615", Colors.green),
            const SizedBox(height: 12),
            _buildContactRow(Icons.email_outlined, "ram.kasoju@gmail.com", Colors.blue),
          ],
        ),
        actionText: "Close",
        onAction: () => Navigator.pop(context),
      );
    } else if (title == "Logout") {
      _showCustomDialog(
        context: context,
        title: "Logout securely?",
        icon: Icons.logout,
        iconColor: Colors.red,
        content: const Text(
          "Are you sure you want to log out of your account? You will need to sign in again to access your orders.",
          style: TextStyle(fontSize: 15, color: Colors.black87, height: 1.4),
          textAlign: TextAlign.center,
        ),
        actionText: "Yes, Logout",
        actionColor: Colors.red,
        showCancel: true,
        onAction: () async {
          await NotificationService.clearToken();
          await GoogleSignIn().signOut();
          await FirebaseAuth.instance.signOut();
          if (!context.mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false,
          );
        },
      );
    }
  }

  Widget _buildContactRow(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(50)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 16),
          Text(
            text,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  void _showCustomDialog({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget content,
    required String actionText,
    required VoidCallback onAction,
    Color actionColor = Colors.orange,
    bool showCancel = false,
  }) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          elevation: 0,
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.rectangle,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 10)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: iconColor.withAlpha(30),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 40, color: iconColor),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 16),
                content,
                const SizedBox(height: 24),
                Row(
                  children: [
                    if (showCancel) ...[
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text("Cancel", style: TextStyle(color: Colors.grey.shade600, fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onAction,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: actionColor,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(actionText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSnackBar(BuildContext context, String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}