import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUsersScreen extends StatelessWidget {
  final String role;
  final bool isEnglish;

  const AdminUsersScreen({
    super.key,
    required this.role,
    required this.isEnglish,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEnglish ? "Manage $role" : "$role مینجمنٹ",
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("users")
            .where("role", isEqualTo: role)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            children: snap.data!.docs.map((doc) {
              final d = doc.data() as Map<String, dynamic>;
              final disabled = d["isDisabled"] ?? false;

              return ListTile(
                title: Text(d["email"] ?? ""),
                subtitle: Text(role),
                trailing: Switch(
                  value: !disabled,
                  onChanged: (v) {
                    FirebaseFirestore.instance
                        .collection("users")
                        .doc(doc.id)
                        .update({"isDisabled": !v});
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
