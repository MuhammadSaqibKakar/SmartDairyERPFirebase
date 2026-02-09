import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Screens
import 'package:smart_dairy_erp/screens/login_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/animals_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/milk_produced_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/inventory_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/employee_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/expenses_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/payment_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/health_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/alerts_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/analytics_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/ai_module_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/owner_dairy_profile_screen.dart';
import 'package:smart_dairy_erp/screens/owner_dashboard_screens/owner_orders_screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  final bool isEnglish;
  final ValueChanged<bool>? onLanguageToggle;

  const OwnerDashboardScreen({
    super.key,
    required this.isEnglish,
    this.onLanguageToggle,
  });

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  late bool isEnglish;
  bool showCode = false;

  @override
  void initState() {
    super.initState();
    isEnglish = widget.isEnglish;
  }

  void _toggleLanguage() {
    setState(() => isEnglish = !isEnglish);
    widget.onLanguageToggle?.call(isEnglish);
  }

  @override
  Widget build(BuildContext context) {
    // CARD COLORS + TEXT + ICON + PAGE ROUTE
    final List<Map<String, dynamic>> items = [
      {
        'label': 'Dairy Profile',
        'urdu': 'ڈیری پروفائل',
        'icon': Icons.store,
        'page': OwnerDairyProfileScreen(isEnglish: isEnglish),
        'color': const Color(0xFF43A047),
      },
      {
        'label': 'Orders',
        'urdu': 'آرڈرز',
        'icon': Icons.receipt_long,
        'page': OwnerOrdersScreen(isEnglish: isEnglish),
        'color': const Color(0xFF00897B),
      },
      {
        'label': 'Animals',
        'urdu': 'جانور',
        'icon': Icons.pets,
        'page': AnimalsScreen(isEnglish: isEnglish),
        'color': const Color(0xFFFF9800),
      },
      {
        'label': 'Milk Records',
        'urdu': 'دودھ ریکارڈ',
        'icon': Icons.local_drink,
        'page': MilkProducedScreen(isEnglish: isEnglish),
        'color': const Color(0xFF1E88E5),
      },
      {
        'label': 'Inventory',
        'urdu': 'اسٹاک',
        'icon': Icons.inventory_2,
        'page': InventoryScreen(isEnglish: isEnglish),
        'color': const Color(0xFF8E24AA),
      },
      {
        'label': 'Employees',
        'urdu': 'ملازمین',
        'icon': Icons.group,
        'page': EmployeesScreen(isEnglish: isEnglish),
        'color': const Color(0xFF1565C0), // FIXED MORE PROFESSIONAL BLUE
      },
      {
        'label': 'Expenses',
        'urdu': 'اخراجات',
        'icon': Icons.money_off,
        'page': ExpensesScreen(isEnglish: isEnglish),
        'color': const Color(0xFFD32F2F),
      },
      {
        'label': 'Payments',
        'urdu': 'ادائیگیاں',
        'icon': Icons.payment,
        'page': PaymentsScreen(isEnglish: isEnglish),
        'color': const Color(0xFF3949AB),
      },
      {
        'label': 'Health',
        'urdu': 'صحت',
        'icon': Icons.health_and_safety,
        'page': HealthScreen(isEnglish: isEnglish),
        'color': const Color(0xFF2E7D32),
      },
      {
        'label': 'Analytics',
        'urdu': 'تجزیات',
        'icon': Icons.analytics,
        'page': AnalyticsScreen(isEnglish: isEnglish),
        'color': const Color(0xFFFFC107),
      },
      {
        'label': 'AI Module',
        'urdu': 'اے آئی',
        'icon': Icons.lightbulb,
        'page': AiModuleScreen(isEnglish: isEnglish),
        'color': const Color(0xFF512DA8),
      },
      {
        'label': 'Alerts',
        'urdu': 'الرٹس',
        'icon': Icons.notifications,
        'page': AlertsScreen(isEnglish: isEnglish),
        'color': const Color(0xFF00ACC1),
      },
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------------- TOP HEADER ----------------
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Smart Dairy",
                    style: TextStyle(
                      fontSize: 22,
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _toggleLanguage,
                        child: Text(
                          isEnglish ? "اردو" : "EN",
                          style: const TextStyle(
                            fontSize: 20,
                            fontFamily: "NotoNastaliq",
                            color: Colors.black87,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.logout, color: Colors.red),
                        onPressed: () async {
                          await FirebaseAuth.instance.signOut();
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (_) => LoginScreen(isEnglish: isEnglish),
                            ),
                            (route) => false,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 18),

              Text(
                isEnglish ? "Good morning," : "صبح بخیر،",
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                  fontFamily: "NotoNastaliq",
                ),
              ),

              Text(
                isEnglish ? "Dairy Owner Dashboard" : "ڈیری اونر ڈیش بورڈ",
                style: TextStyle(
                  fontSize: 30,
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontFamily: isEnglish ? null : "NotoNastaliq",
                ),
              ),

              const SizedBox(height: 20),

              // ---------------- DAIRY CODE CARD ----------------
              FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection("users")
                    .doc(FirebaseAuth.instance.currentUser!.uid)
                    .get(),
                builder: (_, s) {
                  if (!s.hasData) {
                    return const SizedBox(
                      height: 90,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  final data = s.data!.data() as Map<String, dynamic>? ?? {};
                  final code = data["dairyCode"] ?? "Not Set";

                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.green.shade700,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.qr_code,
                              size: 30,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              isEnglish ? "Your Dairy Code" : "آپ کا ڈیری کوڈ",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isEnglish ? 18 : 20,
                                fontFamily: isEnglish ? null : "NotoNastaliq",
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => setState(() => showCode = !showCode),
                              child: Icon(
                                showCode
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                size: 26,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          showCode ? code : "••••••••",
                          style: const TextStyle(
                            fontSize: 28,
                            color: Colors.white,
                            letterSpacing: 2,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 25),

              // ---------------- MODULE CARDS ----------------
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 18,
                  mainAxisSpacing: 18,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (_, i) {
                  final c = items[i];

                  return InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => c['page']),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: c['color'],
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: c['color'].withOpacity(0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              c['icon'],
                              size: 60, // BIGGER ICON
                              color: Colors.white,
                            ),
                            const Spacer(),
                            Text(
                              isEnglish ? c['label'] : c['urdu'],
                              style: TextStyle(
                                fontSize: isEnglish ? 20 : 22,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontFamily: isEnglish ? null : "NotoNastaliq",
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
