import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_dairies_screen.dart';
import 'admin_users_screen.dart';
import 'admin_subscriptions_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  final bool isEnglish;

  const AdminDashboardScreen({super.key, required this.isEnglish});

  Future<int> _countCollection(String collection) async {
    final snap =
        await FirebaseFirestore.instance.collection(collection).get();
    return snap.docs.length;
  }

  Future<int> _countByRole(String role) async {
    final snap = await FirebaseFirestore.instance
        .collection("users")
        .where("role", isEqualTo: role)
        .get();
    return snap.docs.length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: Colors.indigo,
        title: Text(isEnglish ? "Admin Dashboard" : "ایڈمن ڈیش بورڈ"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(24),
        child: GridView.count(
          crossAxisCount: 4,
          crossAxisSpacing: 20,
          mainAxisSpacing: 20,
          children: [
            _card(
              context,
              title: isEnglish ? "Dairies" : "ڈیریاں",
              icon: Icons.store,
              future: _countCollection("dairies"),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdminDairiesScreen(isEnglish: isEnglish),
                ),
              ),
            ),
            _card(
              context,
              title: isEnglish ? "Workers" : "ورکرز",
              icon: Icons.engineering,
              future: _countByRole("Worker"),
              onTap: () => _openUsers(context, "Worker"),
            ),
            _card(
              context,
              title: isEnglish ? "Vets" : "ویٹس",
              icon: Icons.medical_services,
              future: _countByRole("Vet"),
              onTap: () => _openUsers(context, "Vet"),
            ),
            _card(
              context,
              title: isEnglish ? "Buyers" : "خریدار",
              icon: Icons.shopping_cart,
              future: _countByRole("Buyer"),
              onTap: () => _openUsers(context, "Buyer"),
            ),

            // ✅ NEW SUBSCRIPTIONS CARD
            _card(
              context,
              title: isEnglish ? "Subscriptions" : "سبسکرپشنز",
              icon: Icons.subscriptions,
              future: _countCollection("subscriptions"),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      AdminSubscriptionsScreen(isEnglish: isEnglish),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openUsers(BuildContext context, String role) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AdminUsersScreen(role: role, isEnglish: isEnglish),
      ),
    );
  }

  Widget _card(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Future<int> future,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 12),
          ],
        ),
        child: FutureBuilder<int>(
          future: future,
          builder: (_, snap) {
            final value = snap.data ?? 0;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 42, color: Colors.indigo),
                const SizedBox(height: 14),
                Text(
                  value.toString(),
                  style: const TextStyle(
                      fontSize: 30, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(title, style: const TextStyle(color: Colors.grey)),
              ],
            );
          },
        ),
      ),
    );
  }
}
