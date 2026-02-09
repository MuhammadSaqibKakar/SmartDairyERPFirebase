import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class AlertsScreen extends StatefulWidget {
  final bool isEnglish;
  const AlertsScreen({super.key, required this.isEnglish});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get _ownerId => _auth.currentUser!.uid;

  final DateFormat _dateFormat = DateFormat('dd MMM');

  @override
  Widget build(BuildContext context) {
    // we just use this to rebuild when user changes, no fields needed
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEnglish ? "Alerts" : "الرٹس"),
        elevation: 0,
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection("users").doc(_ownerId).snapshots(),
        builder: (_, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          return _buildAllAlerts();
        },
      ),
    );
  }

  Widget _buildAllAlerts() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            widget.isEnglish ? "Critical Alerts" : "اہم الرٹس",
          ),

          _lowInventoryAlerts(),
          const SizedBox(height: 16),

          _expiryAlerts(),
          const SizedBox(height: 16),

          _sickAnimalAlerts(),
          const SizedBox(height: 16),

          _vaccinationAlerts(),
          const SizedBox(height: 16),

          _taskAlerts(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // --------------------------
  // SECTION TITLE
  // --------------------------
  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  // --------------------------
  // LOW INVENTORY ALERTS
  // --------------------------
  Widget _lowInventoryAlerts() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection("users")
          .doc(_ownerId)
          .collection("inventory")
          .where("quantity", isLessThan: 5)
          .snapshots(),
      builder: (_, snapshot) {
        if (!snapshot.hasData) return Container();

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return Container();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _alertHeader(
              icon: Icons.inventory_2,
              color: Colors.red,
              text: widget.isEnglish ? "Low Inventory" : "کم اسٹاک",
            ),
            const SizedBox(height: 6),
            ...docs.map((d) {
              final data = d.data() as Map<String, dynamic>;
              final name = (data["name"] ?? "Item").toString();
              final quantity = data["quantity"] ?? 0;
              final unit = (data["unit"] ?? "").toString();

              return _alertCard(
                color: Colors.red.shade50,
                title: name,
                subtitle: widget.isEnglish
                    ? "Only $quantity $unit left"
                    : "صرف $quantity $unit باقی",
              );
            }).toList(),
          ],
        );
      },
    );
  }

  // --------------------------
  // EXPIRY ALERTS
  // --------------------------
  Widget _expiryAlerts() {
    final now = DateTime.now();
    final next7 = now.add(const Duration(days: 7));

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection("users")
          .doc(_ownerId)
          .collection("inventory")
          .where("expiry", isLessThan: next7)
          .snapshots(),
      builder: (_, snapshot) {
        if (!snapshot.hasData) return Container();
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return Container();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _alertHeader(
              icon: Icons.warning,
              color: Colors.orange,
              text: widget.isEnglish ? "Expiry Soon" : "جلد ختم ہونے والا",
            ),
            const SizedBox(height: 6),
            ...docs.map((d) {
              final data = d.data() as Map<String, dynamic>;
              final name = (data["name"] ?? "Item").toString();
              final expiryRaw = data["expiry"];
              String expiryText = "";

              if (expiryRaw is Timestamp) {
                final expiry = expiryRaw.toDate();
                expiryText = _dateFormat.format(expiry);
              }

              return _alertCard(
                color: Colors.orange.shade50,
                title: name,
                subtitle: widget.isEnglish
                    ? "Expires on $expiryText"
                    : "ختم ہو رہا ہے $expiryText",
              );
            }).toList(),
          ],
        );
      },
    );
  }

  // --------------------------
  // SICK ANIMAL ALERTS
  // --------------------------
  Widget _sickAnimalAlerts() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection("users")
          .doc(_ownerId)
          .collection("animals")
          .where("status", isEqualTo: "Sick")
          .snapshots(),
      builder: (_, snapshot) {
        if (!snapshot.hasData) return Container();
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return Container();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _alertHeader(
              icon: Icons.sick,
              color: Colors.red,
              text: widget.isEnglish ? "Sick Animals" : "بیمار جانور",
            ),
            const SizedBox(height: 6),
            ...docs.map((d) {
              final data = d.data() as Map<String, dynamic>;
              final tag = (data["tag"] ?? "Animal").toString();
              final sicknessNote =
                  (data["sicknessNote"] ?? "").toString(); // ✅ SAFE

              return _alertCard(
                color: Colors.red.shade50,
                title: tag,
                subtitle: sicknessNote.isEmpty
                    ? (widget.isEnglish
                        ? "Marked as sick"
                        : "بیمار کے طور پر مارک کیا گیا")
                    : sicknessNote,
              );
            }).toList(),
          ],
        );
      },
    );
  }

  // --------------------------
  // VACCINATION ALERTS
  // --------------------------
  Widget _vaccinationAlerts() {
    final now = DateTime.now();
    final limit = now.add(const Duration(days: 30));

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection("users")
          .doc(_ownerId)
          .collection("animals")
          .snapshots(),
      builder: (_, snapshot) {
        if (!snapshot.hasData) return Container();
        final docs = snapshot.data!.docs;

        final List<Widget> alerts = [];

        for (final d in docs) {
          final data = d.data() as Map<String, dynamic>;
          final tag = (data["tag"] ?? "Animal").toString();
          final vaccHistory =
              data["vaccinationHistory"] as List<dynamic>? ?? [];

          if (vaccHistory.isEmpty) continue;

          final last = vaccHistory.last;
          if (last is! Map) continue;

          final lastDateRaw = last["date"];
          if (lastDateRaw is! Timestamp) continue;

          final lastDate = lastDateRaw.toDate();
          // Example: if older than 11 months, you might want an alert.
          // Here we just say "soon" if older than limit.
          if (lastDate.isAfter(limit)) continue;

          alerts.add(
            _alertCard(
              color: Colors.blue.shade50,
              title: tag,
              subtitle: widget.isEnglish
                  ? "Vaccination due soon"
                  : "ویکسین جلد متوقع ہے",
            ),
          );
        }

        if (alerts.isEmpty) return Container();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _alertHeader(
              icon: Icons.vaccines,
              color: Colors.blue,
              text: widget.isEnglish ? "Vaccination Alerts" : "ویکسین الرٹس",
            ),
            const SizedBox(height: 6),
            ...alerts,
          ],
        );
      },
    );
  }

  // --------------------------
  // TASK ALERTS
  // --------------------------
  Widget _taskAlerts() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection("tasks")
          .where("ownerId", isEqualTo: _ownerId)
          .where("status", isEqualTo: "pending")
          .snapshots(),
      builder: (_, snapshot) {
        if (!snapshot.hasData) return Container();
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return Container();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _alertHeader(
              icon: Icons.task,
              color: Colors.green,
              text: widget.isEnglish ? "Pending Tasks" : "نامکمل کام",
            ),
            const SizedBox(height: 6),
            ...docs.map((d) {
              final data = d.data() as Map<String, dynamic>;
              final workerName = (data["workerName"] ?? "Worker").toString();
              final title = (data["title"] ?? "").toString();

              return _alertCard(
                color: Colors.green.shade50,
                title: workerName,
                subtitle: title.isEmpty
                    ? (widget.isEnglish
                        ? "Pending task"
                        : "زیرِ تکمیل کام")
                    : title,
              );
            }).toList(),
          ],
        );
      },
    );
  }

  // --------------------------
  // ALERT HEADER ROW
  // --------------------------
  Widget _alertHeader({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  // --------------------------
  // ALERT CARD
  // --------------------------
  Widget _alertCard({
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.notifications_active, color: Colors.black87),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
