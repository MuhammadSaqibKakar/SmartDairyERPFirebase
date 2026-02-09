import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_screen.dart';
// import '../admin/admin_dashboard_screen.dart';
import 'package:smart_dairy_erp/admin/admin_dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool isEnglish = true;

  @override
  void initState() {
    super.initState();
    _startApp();
  }

  Future<void> _startApp() async {
    await Future.delayed(const Duration(seconds: 1));

    final user = FirebaseAuth.instance.currentUser;

    if (!mounted) return;

    // ❌ Not logged in → Login
    if (user == null) {
      _goToLogin();
      return;
    }

    // ✅ Logged in → check role
    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    if (!doc.exists) {
      _goToLogin();
      return;
    }

    final role = doc["role"];

    // 🔐 ADMIN ROUTE
    if (role == "Admin") {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AdminDashboardScreen(isEnglish: isEnglish),
        ),
      );
      return;
    }

    // 👤 ALL OTHER USERS → normal login flow
    _goToLogin();
  }

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(isEnglish: isEnglish),
      ),
    );
  }

  void toggleLang() {
    setState(() => isEnglish = !isEnglish);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // 🌐 Language Button
            Positioned(
              right: 12,
              top: 12,
              child: TextButton(
                onPressed: toggleLang,
                child: Text(isEnglish ? "اردو" : "EN"),
              ),
            ),

            // 🐄 Center Content
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset("assets/images/baby_cow.png", height: 140),
                  const SizedBox(height: 25),
                  Text(
                    isEnglish ? "Smart Dairy ERP" : "سمارٹ ڈیری ای آر پی",
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 25),
                  const CircularProgressIndicator(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
