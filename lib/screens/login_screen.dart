import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// YOUR SERVICES & WIDGETS
import '../services/firebase_service.dart';
import '../widgets/gradient_button.dart';

// SCREENS
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'dashboards/owner_dashboard_screen.dart';
import 'dashboards/worker_dashboard_screen.dart';
import 'dashboards/buyer_dashboard_screen.dart';
import 'dashboards/vet_dashboard_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/worker_profile_setup.dart';

// FIREBASE
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LoginScreen extends StatefulWidget {
  final bool isEnglish;

  const LoginScreen({super.key, required this.isEnglish});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseService service = FirebaseService();
  final _formKey = GlobalKey<FormState>();

  bool isEnglish = true;
  bool showPassword = false;
  bool rememberMe = false;

  final email = TextEditingController();
  final pass = TextEditingController();

  @override
  void initState() {
    super.initState();
    isEnglish = widget.isEnglish;
    _loadRememberedData();
  }

  void toggleLang() {
    setState(() => isEnglish = !isEnglish);
  }

  // Load saved login details
  Future<void> _loadRememberedData() async {
    final prefs = await SharedPreferences.getInstance();
    rememberMe = prefs.getBool("rememberMe") ?? false;

    if (rememberMe) {
      email.text = prefs.getString("savedEmail") ?? "";
      pass.text = prefs.getString("savedPass") ?? "";
    }

    setState(() {});
  }

  // Save login details
  Future<void> _saveRememberedData() async {
    final prefs = await SharedPreferences.getInstance();

    if (rememberMe) {
      await prefs.setBool("rememberMe", true);
      await prefs.setString("savedEmail", email.text.trim());
      await prefs.setString("savedPass", pass.text.trim());
    } else {
      await prefs.remove("rememberMe");
      await prefs.remove("savedEmail");
      await prefs.remove("savedPass");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff3f6fd),

      // ⭐ THIS FIXES KEYBOARD OVERFLOW
      resizeToAvoidBottomInset: true,

      body: SafeArea(
        child: SingleChildScrollView(        // ⭐ THIS LETS SCREEN SCROLL
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // LANGUAGE SWITCH
              Align(
                alignment: Alignment.topRight,
                child: TextButton(
                  onPressed: toggleLang,
                  child: Text(
                    isEnglish ? "اردو" : "EN",
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // LOGO
              Image.asset("assets/images/baby_cow.png", height: 120),

              const SizedBox(height: 20),

              Text(
                isEnglish ? "Welcome Back!" : "خوش آمدید!",
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                isEnglish ? "Login to continue" : "جاری رکھنے کے لیے لاگ ان کریں",
                style: const TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 30),

              // FORM
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    // EMAIL
                    TextFormField(
                      controller: email,
                      decoration: _input(isEnglish ? "Email" : "ای میل"),
                      validator: (v) =>
                          v!.isEmpty ? (isEnglish ? "Enter email" : "ای میل درج کریں") : null,
                    ),
                    const SizedBox(height: 16),

                    // PASSWORD
                    TextFormField(
                      controller: pass,
                      obscureText: !showPassword,
                      decoration: _input(isEnglish ? "Password" : "پاس ورڈ").copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(showPassword
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () => setState(() => showPassword = !showPassword),
                        ),
                      ),
                      validator: (v) =>
                          v!.isEmpty ? (isEnglish ? "Enter password" : "پاس ورڈ درج کریں") : null,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // REMEMBER ME
              Row(
                children: [
                  Checkbox(
                    value: rememberMe,
                    onChanged: (v) => setState(() => rememberMe = v!),
                  ),
                  Text(isEnglish ? "Remember me" : "مجھے یاد رکھیں"),
                ],
              ),

              const SizedBox(height: 15),

              // LOGIN BUTTON
              GradientButton(
                text: isEnglish ? "Login" : "لاگ ان",
                onPressed: _login,
              ),

              const SizedBox(height: 20),

              // Forgot Password
              TextButton(
                child: Text(isEnglish ? "Forgot password?" : "پاس ورڈ بھول گئے؟"),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ForgotPasswordScreen(isEnglish: isEnglish),
                    ),
                  );
                },
              ),

              // Create Account
              TextButton(
                child:
                    Text(isEnglish ? "Create new account" : "نیا اکاؤنٹ بنائیں"),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RegisterScreen(isEnglish: isEnglish),
                    ),
                  );
                },
              ),

              const SizedBox(height: 30), // ⭐ SPACE ADDED
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _input(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  // =====================================================
  // LOGIN LOGIC (FIXED)
  // =====================================================
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    final role = await service.login(
      email.text.trim(),
      pass.text.trim(),
    );

    if (role == "NOT_VERIFIED") {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEnglish ? "Email not verified" : "ای میل ویریفائی نہیں ہوئی")),
      );
      return;
    }

    if (role == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEnglish ? "Invalid credentials" : "غلط معلومات")),
      );
      return;
    }

    await _saveRememberedData();

    // GET USER FIRESTORE DATA
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final snap =
        await FirebaseFirestore.instance.collection("users").doc(uid).get();
    final data = snap.data()!;

    final userRole = data["role"] ?? "Owner";
    final ownerId = data["ownerId"] ?? "";
    final dairyCode = data["dairyCode"] ?? "";

    late Widget screen;

    if (userRole == "Owner") {
      screen = OwnerDashboardScreen(isEnglish: isEnglish);
    } else if (userRole == "Worker") {
      if ((data["name"] == null || data["name"].toString().isEmpty) ||
          (data["phone"] == null || data["phone"].toString().isEmpty)) {
        screen = WorkerProfileSetupScreen(isEnglish: isEnglish);
      } else {
        screen = WorkerDashboardScreen(
          isEnglish: isEnglish,
          ownerId: ownerId,
          dairyCode: dairyCode,
        );
      }
    } else if (userRole == "Buyer") {
      screen = BuyerDashboardScreen(isEnglish: isEnglish);
    } else {
      screen = VetDashboardScreen(isEnglish: isEnglish);
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }
}
