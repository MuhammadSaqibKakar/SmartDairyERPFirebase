import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_dairy_erp/screens/login_screen.dart';

// Worker Screens
import 'package:smart_dairy_erp/screens/worker_dashboard_screens/worker_tasks_screen.dart';
import 'package:smart_dairy_erp/screens/worker_dashboard_screens/worker_assigned_animals_screen.dart';
import 'package:smart_dairy_erp/screens/worker_dashboard_screens/worker_inventory_tasks_screen.dart';
import 'package:smart_dairy_erp/screens/worker_dashboard_screens/worker_attendance_screen.dart';
import 'package:smart_dairy_erp/screens/worker_dashboard_screens/worker_alerts_screen.dart';
import 'package:smart_dairy_erp/screens/worker_dashboard_screens/worker_profile_screen.dart';
import 'package:smart_dairy_erp/screens/worker_dashboard_screens/worker_milk_produced_screen.dart'; // ✅ ADD MILK SCREEN

class WorkerDashboardScreen extends StatefulWidget {
  final bool isEnglish;
  final String ownerId;
  final String dairyCode;
  final ValueChanged<bool>? onLanguageToggle;

  const WorkerDashboardScreen({
    super.key,
    required this.isEnglish,
    required this.ownerId,
    required this.dairyCode,
    this.onLanguageToggle,
  });

  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  late bool isEnglish;
  String dairyName = "Loading...";

  @override
  void initState() {
    super.initState();
    isEnglish = widget.isEnglish;
    loadDairyName();
  }

  Future<void> loadDairyName() async {
    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(widget.ownerId)
        .get();

    setState(() {
      dairyName = doc.data()?["dairyName"] ?? "My Dairy";
    });
  }

  void _toggleLanguage() {
    setState(() => isEnglish = !isEnglish);
    widget.onLanguageToggle?.call(isEnglish);
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isEnglish ? "Logout" : "لاگ آؤٹ"),
        content: Text(
          isEnglish
              ? "Are you sure you want to logout?"
              : "کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟",
          style: TextStyle(fontFamily: isEnglish ? null : "NotoNastaliq"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(isEnglish ? "Cancel" : "منسوخ"),
          ),
          TextButton(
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
            child: Text(isEnglish ? "Logout" : "لاگ آؤٹ"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> items = [
      {
        'label': 'My Tasks',
        'urdu': 'میرے کام',
        'icon': Icons.task,
        'color': const Color(0xFF43A047),
        'page': WorkerTasksScreen(
          isEnglish: isEnglish,
          dairyCode: widget.dairyCode,
        ),
      },
      {
        'label': 'Assigned Animals',
        'urdu': 'تفویض شدہ جانور',
        'icon': Icons.pets,
        'color': const Color(0xFFFF9800),
        'page': WorkerAssignedAnimalsScreen(
          isEnglish: isEnglish,
          dairyCode: widget.dairyCode,
        ),
      },

      // ================= ADD MILK (3rd POSITION) =================
      {
        'label': 'Add Milk',
        'urdu': 'دودھ درج کریں',
        'icon': Icons.local_drink,
        'color': const Color(0xFF00897B), // 🌿 NICE TEAL COLOR
        'page': WorkerMilkProducedScreen(
          ownerId: widget.ownerId,
          isEnglish: isEnglish, // ✅ ADDED
        ),
      },

      {
        'label': 'Inventory Tasks',
        'urdu': 'اسٹاک کے کام',
        'icon': Icons.inventory_2,
        'color': const Color(0xFF8E24AA),
        'page': WorkerInventoryTasksScreen(
          isEnglish: isEnglish,
          dairyCode: widget.dairyCode,
        ),
      },
      {
        'label': 'Attendance',
        'urdu': 'حاضری',
        'icon': Icons.access_time,
        'color': const Color(0xFF1565C0),
        'page': WorkerAttendanceScreen(
          isEnglish: isEnglish,
          dairyCode: widget.dairyCode,
        ),
      },
      {
        'label': 'Alerts',
        'urdu': 'الرٹس',
        'icon': Icons.notifications,
        'color': const Color(0xFFD32F2F),
        'page': WorkerAlertsScreen(
          isEnglish: isEnglish,
          dairyCode: widget.dairyCode,
        ),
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
              // ---------------- HEADER ----------------
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    dairyName,
                    style: const TextStyle(
                      fontSize: 24,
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
                        icon: const Icon(Icons.person, color: Colors.black87),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  WorkerProfileScreen(isEnglish: isEnglish),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.logout, color: Colors.red),
                        onPressed: _showLogoutDialog,
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 20),

              Text(
                isEnglish ? "Worker Dashboard" : "ورکر ڈیش بورڈ",
                style: TextStyle(
                  fontSize: 30,
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontFamily: isEnglish ? null : "NotoNastaliq",
                ),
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
                  childAspectRatio: 1.05,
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
                            color: c['color'].withOpacity(0.35),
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
                            Icon(c['icon'], size: 55, color: Colors.white),
                            const SizedBox(height: 10),
                            Expanded(
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: Text(
                                  isEnglish ? c['label'] : c['urdu'],
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: isEnglish ? 20 : 22,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: isEnglish
                                        ? null
                                        : "NotoNastaliq",
                                  ),
                                ),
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
