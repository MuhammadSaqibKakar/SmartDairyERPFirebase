import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminSubscriptionsScreen extends StatelessWidget {
  final bool isEnglish;

  const AdminSubscriptionsScreen({super.key, required this.isEnglish});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEnglish ? "Subscriptions" : "سبسکرپشنز",
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("subscriptions")
            .orderBy("endDate", descending: true)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.data!.docs.isEmpty) {
            return Center(
              child: Text(
                isEnglish
                    ? "No subscriptions yet"
                    : "ابھی کوئی سبسکرپشن نہیں",
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: snap.data!.docs.map((doc) {
              final d = doc.data() as Map<String, dynamic>;
              final start = (d["startDate"] as Timestamp?)?.toDate();
              final end = (d["endDate"] as Timestamp?)?.toDate();
              final active = d["isActive"] ?? false;

              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: ListTile(
                  title: Text(d["dairyName"] ?? "Dairy"),
                  subtitle: Text(
                    "${isEnglish ? "Plan" : "پلان"}: ${d["plan"]}\n"
                    "${isEnglish ? "Valid" : "مدت"}: "
                    "${_fmt(start)} → ${_fmt(end)}",
                  ),
                  trailing: Chip(
                    label: Text(
                      active
                          ? (isEnglish ? "Active" : "فعال")
                          : (isEnglish ? "Expired" : "ختم"),
                    ),
                    backgroundColor:
                        active ? Colors.green.shade100 : Colors.red.shade100,
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  String _fmt(DateTime? d) {
    if (d == null) return "--";
    return DateFormat("dd MMM yyyy").format(d);
  }
}
