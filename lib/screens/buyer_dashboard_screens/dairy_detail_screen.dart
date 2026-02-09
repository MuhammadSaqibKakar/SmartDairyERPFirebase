import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'buyer_order_tracking_screen.dart';

class DairyDetailScreen extends StatefulWidget {
  final bool isEnglish;
  final String dairyId;
  final Map dairyData;

  const DairyDetailScreen({
    super.key,
    required this.isEnglish,
    required this.dairyId,
    required this.dairyData,
  });

  @override
  State<DairyDetailScreen> createState() => _DairyDetailScreenState();
}

class _DairyDetailScreenState extends State<DairyDetailScreen> {
  final TextEditingController qtyCtrl = TextEditingController();
  String paymentMethod = "cash";

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  @override
  void dispose() {
    qtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (qtyCtrl.text.isEmpty || int.tryParse(qtyCtrl.text) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEnglish
                ? "Enter valid quantity"
                : "صحیح مقدار درج کریں",
          ),
        ),
      );
      return;
    }

    final int qty = int.parse(qtyCtrl.text);
    final num priceNum = widget.dairyData['price'] ?? 0;
    final int price = priceNum.toInt();
    final int total = qty * price;

    // Optional: check against available milk
    final num availableNum = widget.dairyData['milkAvailable'] ?? 0;
    final int available = availableNum.toInt();
    if (available > 0 && qty > available) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEnglish
                ? "Requested quantity exceeds available milk."
                : "درخواست کی گئی مقدار دستیاب دودھ سے زیادہ ہے۔",
          ),
        ),
      );
      return;
    }

    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEnglish
                ? "Please login again."
                : "براہ کرم دوبارہ لاگ ان کریں۔",
          ),
        ),
      );
      return;
    }

    final buyerDoc =
        await _firestore.collection("users").doc(user.uid).get();
    final buyerData =
        buyerDoc.data() ?? {};

    final String buyerName = buyerData['name']?.toString() ?? 'Buyer';
    final String buyerPhone = buyerData['phone']?.toString() ?? '';
    final String dairyName =
        widget.dairyData['name']?.toString() ?? 'Dairy';
    final String ownerId =
        widget.dairyData['ownerId']?.toString() ?? ''; // for owner queries

    // Create order document
    final orderRef = await _firestore.collection("orders").add({
      "dairyId": widget.dairyId,
      "dairyName": dairyName,
      "ownerId": ownerId,
      "buyerId": user.uid,
      "buyerName": buyerName,
      "buyerPhone": buyerPhone,
      "qty": qty,
      "price": price,
      "totalAmount": total,
      "paymentMethod": paymentMethod, // cash | online
      "status": "pending", // pending | confirmed | payment_pending | paid | completed | cancelled
      "createdAt": FieldValue.serverTimestamp(),
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BuyerOrderTrackingScreen(
          isEnglish: widget.isEnglish,
          orderId: orderRef.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.dairyData;
    final name = data['name']?.toString() ?? 'Dairy';
    final city = data['city']?.toString() ?? '';
    final address = data['address']?.toString() ?? '';
    final description = data['description']?.toString() ?? '';
    final num priceNum = data['price'] ?? 0;
    final int price = priceNum.toInt();
    final num availNum = data['milkAvailable'] ?? 0;
    final int milkAvailable = availNum.toInt();
    final phone = data['phone']?.toString() ?? '';
    final rating = (data['rating'] ?? 0).toDouble();
    final whatsapp = data['whatsapp']?.toString() ?? phone;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEnglish ? "Dairy Details" : "ڈیری کی تفصیل",
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // NAME + RATING
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.orange),
                      const SizedBox(width: 4),
                      Text(rating.toStringAsFixed(1)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (city.isNotEmpty)
                Text("📍 $city", style: const TextStyle(color: Colors.black54)),
              if (address.isNotEmpty)
                Text(address, style: const TextStyle(color: Colors.black54)),

              if (description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  description,
                  style: const TextStyle(color: Colors.black87),
                ),
              ],

              const SizedBox(height: 12),

              Text("💰 Rs $price / ${widget.isEnglish ? "Liter" : "لیٹر"}"),
              Text("🥛 ${widget.isEnglish ? "Available" : "دستیاب"}: $milkAvailable L"),
              Text("📞 $phone"),
              if (whatsapp.isNotEmpty)
                Text("📲 WhatsApp: $whatsapp"),

              const SizedBox(height: 20),

              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: widget.isEnglish
                      ? "Quantity (L)"
                      : "مقدار (لیٹر)",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              Text(
                widget.isEnglish
                    ? "Select Payment Method"
                    : "ادائیگی کا طریقہ",
              ),
              RadioListTile<String>(
                value: "cash",
                groupValue: paymentMethod,
                title: Text(widget.isEnglish ? "Cash" : "نقد"),
                onChanged: (v) =>
                    setState(() => paymentMethod = v ?? "cash"),
              ),
              RadioListTile<String>(
                value: "online",
                groupValue: paymentMethod,
                title: Text(widget.isEnglish ? "Online Transfer" : "آن لائن ادائیگی"),
                onChanged: (v) =>
                    setState(() => paymentMethod = v ?? "online"),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _placeOrder,
                  child: Text(
                    widget.isEnglish ? "Place Order" : "آرڈر کریں",
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
