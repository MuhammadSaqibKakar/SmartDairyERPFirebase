import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:smart_dairy_erp/screens/login_screen.dart';

// Vet Screens
import 'package:smart_dairy_erp/screens/vet_dashboard_screens/vet_appointments_screen.dart';
import 'package:smart_dairy_erp/screens/vet_dashboard_screens/vet_health_records_screen.dart';
import 'package:smart_dairy_erp/screens/vet_dashboard_screens/vet_messages_screen.dart';
import 'package:smart_dairy_erp/screens/vet_dashboard_screens/vet_profile_screen.dart';

class VetDashboardScreen extends StatefulWidget {
  final bool isEnglish;
  final ValueChanged<bool>? onLanguageToggle;

  const VetDashboardScreen({
    super.key,
    required this.isEnglish,
    this.onLanguageToggle,
  });

  @override
  State<VetDashboardScreen> createState() => _VetDashboardScreenState();
}

class _VetDashboardScreenState extends State<VetDashboardScreen> {
  late bool isEnglish;
  String vetName = "Loading...";

  @override
  void initState() {
    super.initState();
    isEnglish = widget.isEnglish;
    _loadVetName();
  }

  Future<void> _loadVetName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    setState(() {
      vetName = (doc.data()?["name"] ?? "Vet Expert").toString();
    });
  }

  void _toggleLanguage() {
    setState(() => isEnglish = !isEnglish);
    widget.onLanguageToggle?.call(isEnglish);
  }

  void _logoutPopup() {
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
            child: Text(
              isEnglish ? "Logout" : "لاگ آؤٹ",
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> items = [
      {
        'label': 'Appointments',
        'urdu': 'اپائنٹمنٹس',
        'icon': Icons.medical_services,
        'color': const Color(0xFF43A047),
        'page': VetAppointmentsScreen(isEnglish: isEnglish),
      },
      {
        'label': 'Health Records',
        'urdu': 'صحت کے ریکارڈ',
        'icon': Icons.pets,
        'color': const Color(0xFFFF9800),
        'page': VetHealthRecordsScreen(isEnglish: isEnglish),
      },
      {
        'label': 'Messages',
        'urdu': 'پیغامات',
        'icon': Icons.chat,
        'color': const Color(0xFF1565C0),
        'page': VetMessagesScreen(isEnglish: isEnglish),
      },
      {
        'label': 'Profile',
        'urdu': 'پروفائل',
        'icon': Icons.person,
        'color': const Color(0xFF8E24AA),
        'page': VetProfileScreen(isEnglish: isEnglish),
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ---------------- TOP BAR ----------------
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEnglish ? "Vet Dashboard" : "ویٹ ڈاکٹر ڈیش بورڈ",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: Colors.black87,
                      fontFamily: isEnglish ? null : "NotoNastaliq",
                    ),
                  ),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _toggleLanguage,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(.05),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            isEnglish ? "اردو" : "EN",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              fontFamily: "NotoNastaliq",
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        icon: const Icon(Icons.logout, color: Colors.red),
                        onPressed: _logoutPopup,
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // ---------------- GREETING CARD ----------------
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF1E88E5),
                      Color(0xFF1565C0),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEnglish ? "Welcome back 👋" : "خوش آمدید 👋",
                      style: TextStyle(
                        color: Colors.white.withOpacity(.9),
                        fontSize: 14,
                        fontFamily: isEnglish ? null : "NotoNastaliq",
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      vetName,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        fontFamily: isEnglish ? null : "NotoNastaliq",
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // ---------------- GRID ----------------
              Expanded(
                child: GridView.builder(
                  itemCount: items.length,
                  padding: const EdgeInsets.only(bottom: 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 18,
                    mainAxisSpacing: 18,
                    childAspectRatio: 1.05,
                  ),
                  itemBuilder: (_, i) {
                    final c = items[i];

                    return InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => c['page']),
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              c['color'],
                              c['color'].withOpacity(.85),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: c['color'].withOpacity(.35),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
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
                                size: 52,
                                color: Colors.white,
                              ),
                              const Spacer(),
                              Text(
                                isEnglish ? c['label'] : c['urdu'],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isEnglish ? 19 : 21,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontFamily:
                                      isEnglish ? null : "NotoNastaliq",
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
