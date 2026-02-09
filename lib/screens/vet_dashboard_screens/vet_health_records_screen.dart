import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class VetHealthRecordsScreen extends StatefulWidget {
  final bool isEnglish;
  const VetHealthRecordsScreen({super.key, required this.isEnglish});

  @override
  State<VetHealthRecordsScreen> createState() =>
      _VetHealthRecordsScreenState();
}

class _VetHealthRecordsScreenState extends State<VetHealthRecordsScreen> {
  String get vetId => FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection("health_records")
        .where("vetId", isEqualTo: vetId);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F9),
      appBar: AppBar(
        title: Text(
          widget.isEnglish ? "Health Records" : "صحت کے ریکارڈ",
        ),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text(
                widget.isEnglish
                    ? "No treated animals yet"
                    : "ابھی کوئی علاج شدہ جانور موجود نہیں",
                style: const TextStyle(color: Colors.grey),
              ),
            );
          }

          final docs = snapshot.data!.docs;

          docs.sort((a, b) {
            final ta = (a['timestamp'] as Timestamp?)?.toDate() ??
                DateTime(2000);
            final tb = (b['timestamp'] as Timestamp?)?.toDate() ??
                DateTime(2000);
            return tb.compareTo(ta);
          });

          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: docs.length,
            itemBuilder: (_, i) => _recordCard(docs[i]),
          );
        },
      ),
    );
  }

  // ================= HEALTH RECORD CARD =================
  Widget _recordCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final animalId = data['animalId'] ?? 'Unknown';
    final owner = data['ownerName'] ?? '';
    final diagnosis = data['diagnosis'] ?? '';
    final treatment = data['treatment'] ?? '';
    final medicine = data['medicine'] ?? '';
    final followUp = data['followUpDate'] ?? '';
    final status = data['status'];

    final Timestamp? ts = data['timestamp'];
    final dateText = ts == null
        ? ''
        : DateFormat('dd MMM yyyy').format(ts.toDate());

    // ✅ FIX: determine completion safely
    final bool completed =
        status == 'completed' || treatment == 'Treatment completed';

    final statusColor = completed ? Colors.green : Colors.orange;
    final statusText = completed
        ? (widget.isEnglish ? "Completed" : "مکمل")
        : (widget.isEnglish ? "Under Treatment" : "زیر علاج");

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                animalId,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          if (owner.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              "${widget.isEnglish ? "Owner" : "مالک"}: $owner",
              style: const TextStyle(color: Colors.grey),
            ),
          ],

          if (dateText.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              dateText,
              style: const TextStyle(color: Colors.grey),
            ),
          ],

          const SizedBox(height: 10),

          if (diagnosis.isNotEmpty)
            _infoRow(
              widget.isEnglish ? "Diagnosis" : "تشخیص",
              diagnosis,
            ),

          if (treatment.isNotEmpty)
            _infoRow(
              widget.isEnglish ? "Treatment" : "علاج",
              treatment,
            ),

          if (medicine.isNotEmpty)
            _infoRow(
              widget.isEnglish ? "Medicine" : "دوائی",
              medicine,
            ),

          if (followUp.isNotEmpty)
            _infoRow(
              widget.isEnglish ? "Follow up" : "فالو اپ",
              followUp,
            ),
        ],
      ),
    );
  }

  Widget _infoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.black87, fontSize: 14),
          children: [
            TextSpan(
              text: "$title: ",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
