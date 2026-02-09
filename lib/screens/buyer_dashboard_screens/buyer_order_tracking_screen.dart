import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'dairy_rating_screen.dart';

class BuyerOrderTrackingScreen extends StatelessWidget {
  final bool isEnglish;
  final String orderId;

  const BuyerOrderTrackingScreen({
    super.key,
    required this.isEnglish,
    required this.orderId,
  });

  @override
  Widget build(BuildContext context) {
    final orderRef =
        FirebaseFirestore.instance.collection("orders").doc(orderId);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEnglish ? "Order Status" : "آرڈر کی صورتحال"),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: orderRef.snapshots(),
        builder: (_, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Center(
              child: Text(
                isEnglish
                    ? "Order not found."
                    : "آرڈر نہیں ملا۔",
              ),
            );
          }

          final data =
              snapshot.data!.data() as Map<String, dynamic>? ?? {};
          final status = data['status']?.toString() ?? 'pending';

          String statusText;
          switch (status) {
            case 'pending':
              statusText = isEnglish
                  ? "Pending (waiting for dairy confirmation)"
                  : "زیر التواء (ڈیری کی تصدیق کا انتظار)";
              break;
            case 'confirmed':
              statusText = isEnglish
                  ? "Confirmed by dairy"
                  : "ڈیری نے تصدیق کر دی";
              break;
            case 'payment_pending':
              statusText = isEnglish
                  ? "Waiting for payment"
                  : "ادائیگی کا انتظار";
              break;
            case 'paid':
              statusText = isEnglish
                  ? "Payment received"
                  : "ادائیگی موصول ہوگئی";
              break;
            case 'completed':
              statusText = isEnglish
                  ? "Completed"
                  : "مکمل ہو گیا";
              break;
            case 'cancelled':
              statusText = isEnglish
                  ? "Cancelled"
                  : "منسوخ کر دیا گیا";
              break;
            default:
              statusText = status;
          }

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Dairy: ${data['dairyName']}",
                  style: const TextStyle(fontSize: 18),
                ),
                Text("Quantity: ${data['qty']} L"),
                Text("Total: Rs ${data['totalAmount']}"),
                Text("Payment: ${data['paymentMethod']}"),
                const SizedBox(height: 20),
                Text(
                  isEnglish ? "Current Status:" : "موجودہ صورتحال:",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  statusText,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                if (status == "completed") ...[
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DairyRatingScreen(
                              dairyId: data['dairyId'],
                              dairyName: data['dairyName'],
                              isEnglish: isEnglish,
                            ),
                          ),
                        );
                      },
                      child: Text(
                        isEnglish ? "Rate Dairy" : "ریٹنگ دیں",
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
