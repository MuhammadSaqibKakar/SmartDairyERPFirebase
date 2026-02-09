import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class VetAppointmentsScreen extends StatelessWidget {
  final bool isEnglish;
  const VetAppointmentsScreen({super.key, required this.isEnglish});

  @override
  Widget build(BuildContext context) {
    final vetId = FirebaseAuth.instance.currentUser!.uid;

    // ✅ NO orderBy (prevents infinite loading)
    final query = FirebaseFirestore.instance
        .collection('appointments')
        .where('vetId', isEqualTo: vetId);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEnglish ? 'Appointments' : 'اپائنٹمنٹس'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: query.snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(
              child: Text(isEnglish
                  ? 'Failed to load appointments'
                  : 'اپائنٹمنٹس لوڈ نہیں ہو سکیں'),
            );
          }

          final docs = snap.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Text(isEnglish
                  ? 'No appointments yet.'
                  : 'ابھی کوئی اپائنٹمنٹ نہیں۔'),
            );
          }

          // ✅ SAFE client-side sort
          docs.sort((a, b) {
            final ta =
                (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
            final tb =
                (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
            return (tb?.toDate() ?? DateTime(2000))
                .compareTo(ta?.toDate() ?? DateTime(2000));
          });

          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = docs[i];
              final data = d.data() as Map<String, dynamic>;

              final ownerName = data['ownerName'] ?? '-';
              final animalId = data['animalId'] ?? '-';
              final issue = data['issue'] ?? '-';
              final status = data['status'] ?? 'pending';

              DateTime? dt;
              if (data['appointmentDateTime'] is Timestamp) {
                dt = (data['appointmentDateTime'] as Timestamp).toDate();
              } else if (data['preferredDateTime'] is Timestamp) {
                dt = (data['preferredDateTime'] as Timestamp).toDate();
              }

              final timeText = dt == null
                  ? (isEnglish ? 'Not scheduled' : 'وقت مقرر نہیں')
                  : DateFormat('dd MMM, hh:mm a').format(dt);

              Color c;
              String statusText;

              switch (status) {
                case 'accepted':
                  c = Colors.blue;
                  statusText = isEnglish ? 'Accepted' : 'قبول شدہ';
                  break;
                case 'completed':
                  c = Colors.green;
                  statusText = isEnglish ? 'Completed' : 'مکمل';
                  break;
                case 'rejected':
                  c = Colors.red;
                  statusText = isEnglish ? 'Rejected' : 'مسترد';
                  break;
                default:
                  c = Colors.orange;
                  statusText = isEnglish ? 'Pending' : 'زیر التواء';
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(ownerName,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: c.withOpacity(.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(statusText,
                              style: TextStyle(
                                  color: c, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('${isEnglish ? "Animal" : "جانور"}: $animalId'),
                    Text('${isEnglish ? "Issue" : "مسئلہ"}: $issue'),
                    Text('${isEnglish ? "Time" : "وقت"}: $timeText'),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (status == 'pending')
                          _btn(
                            Icons.check,
                            Colors.green,
                            isEnglish ? 'Accept' : 'قبول',
                            () => _accept(context, d),
                          ),
                        if (status == 'pending') const SizedBox(width: 10),
                        if (status == 'pending')
                          _btn(
                            Icons.close,
                            Colors.red,
                            isEnglish ? 'Reject' : 'رد',
                            () =>
                                d.reference.update({'status': 'rejected'}),
                          ),
                        if (status == 'accepted')
                          _btn(
                            Icons.check_circle,
                            Colors.green,
                            isEnglish ? 'Complete' : 'مکمل',
                            () => _complete(d, data),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _btn(
      IconData icon, Color c, String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: c.withOpacity(.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: c),
            const SizedBox(width: 6),
            Text(text,
                style:
                    TextStyle(color: c, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Future<void> _accept(
      BuildContext context, QueryDocumentSnapshot d) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 12, minute: 0),
    );
    if (time == null) return;

    final dt = DateTime(
        date.year, date.month, date.day, time.hour, time.minute);

    await d.reference.update({
      'status': 'accepted',
      'appointmentDateTime': Timestamp.fromDate(dt),
    });
  }

  Future<void> _complete(
      QueryDocumentSnapshot d, Map<String, dynamic> data) async {
    await d.reference.update({'status': 'completed'});

    await FirebaseFirestore.instance
        .collection('health_records')
        .add({
      'vetId': FirebaseAuth.instance.currentUser!.uid,
      'appointmentId': d.id,
      'animalId': data['animalId'],
      'ownerId': data['ownerId'],
      'ownerName': data['ownerName'],
      'diagnosis': data['issue'],
      'treatment': 'Treatment completed',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}
