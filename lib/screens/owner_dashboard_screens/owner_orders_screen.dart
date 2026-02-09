import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class OwnerOrdersScreen extends StatelessWidget {
  final bool isEnglish;

  const OwnerOrdersScreen({super.key, required this.isEnglish});

  @override
  Widget build(BuildContext context) {
    final ownerId = FirebaseAuth.instance.currentUser!.uid;

    final ordersQuery = FirebaseFirestore.instance
        .collection('orders')
        .where('ownerId', isEqualTo: ownerId); // ❗ Removed orderBy

    return Scaffold(
      appBar: AppBar(
        title: Text(isEnglish ? 'Buyer Orders' : 'خریدار آرڈرز'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: ordersQuery.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                isEnglish
                    ? "Error loading orders"
                    : "آرڈرز لوڈ کرنے میں مسئلہ",
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Text(
                isEnglish ? "No orders yet." : "ابھی کوئی آرڈر نہیں۔",
              ),
            );
          }

          // ⭐ SORT HERE IN DART SAFELY
          docs.sort((a, b) {
            final aDate = (a['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.fromMillisecondsSinceEpoch(0);
            final bDate = (b['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.fromMillisecondsSinceEpoch(0);
            return bDate.compareTo(aDate);
          });

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final doc = docs[i];
              final data = doc.data() as Map<String, dynamic>;

              final buyerName = data['buyerName'] ?? 'Buyer';
              final qty = data['qty'] ?? 0;
              final totalAmount = data['totalAmount'] ?? 0;
              final paymentMethod = data['paymentMethod'] ?? 'cash';
              final status = data['status'] ?? 'pending';

              Color statusColor;
              switch (status) {
                case 'accepted':
                  statusColor = Colors.blue;
                  break;
                case 'completed':
                  statusColor = Colors.green;
                  break;
                case 'rejected':
                  statusColor = Colors.red;
                  break;
                default:
                  statusColor = Colors.orange;
              }

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            buyerName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${isEnglish ? "Quantity" : "مقدار"}: $qty L'),
                      Text('${isEnglish ? "Total" : "کل"}: Rs $totalAmount'),
                      Text('${isEnglish ? "Payment" : "ادائیگی"}: $paymentMethod'),

                      const SizedBox(height: 10),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (status == 'pending') ...[
                            TextButton(
                              onPressed: () =>
                                  _updateStatus(doc, 'accepted', context),
                              child: Text(
                                isEnglish ? 'Accept' : 'قبول کریں',
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _updateStatus(doc, 'rejected', context),
                              child: Text(
                                isEnglish ? 'Reject' : 'رد کریں',
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                          if (status == 'accepted')
                            TextButton(
                              onPressed: () =>
                                  _updateStatus(doc, 'completed', context),
                              child: Text(
                                isEnglish ? 'Mark Completed' : 'مکمل کریں',
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _updateStatus(
      DocumentSnapshot doc, String newStatus, BuildContext context) async {
    try {
      await doc.reference.update({'status': newStatus});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEnglish
                ? 'Status updated to $newStatus'
                : 'سٹیٹس $newStatus ہوگیا',
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }
}
