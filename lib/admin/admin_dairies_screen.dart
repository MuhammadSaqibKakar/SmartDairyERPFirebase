import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminDairiesScreen extends StatelessWidget {
  final bool isEnglish;

  const AdminDairiesScreen({super.key, required this.isEnglish});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEnglish ? "Manage Dairies" : "ڈیری مینجمنٹ"),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("dairies")
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            children: snap.data!.docs.map((doc) {
              final d = doc.data() as Map<String, dynamic>;
              final isLive = d["isLive"] ?? true;

              return ListTile(
                title: Text(d["name"] ?? "Dairy"),
                subtitle: Text(d["city"] ?? ""),
                trailing: Switch(
                  value: isLive,
                  onChanged: (v) {
                    FirebaseFirestore.instance
                        .collection("dairies")
                        .doc(doc.id)
                        .update({"isLive": v});
                  },
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
