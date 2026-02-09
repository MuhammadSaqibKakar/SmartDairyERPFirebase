import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:screenshot/screenshot.dart';
import 'package:path_provider/path_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class SlipFormScreen extends StatefulWidget {
  final bool isEnglish;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;

  const SlipFormScreen({
    super.key,
    required this.isEnglish,
    required this.buyerId,
    required this.buyerName,
    required this.buyerPhone,
  });

  @override
  State<SlipFormScreen> createState() => _SlipFormScreenState();
}

class _SlipFormScreenState extends State<SlipFormScreen> {
  final ScreenshotController screenshotController = ScreenshotController();
  final TextEditingController priceCtrl = TextEditingController();
  final TextEditingController litresCtrl = TextEditingController();

  String dairyName = "My Dairy";

  TextStyle get _urdu => const TextStyle(fontFamily: 'NotoNastaliq');

  @override
  void initState() {
    super.initState();
    _loadDairyName();
  }

  @override
  void dispose() {
    priceCtrl.dispose();
    litresCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDairyName() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final snap =
        await FirebaseFirestore.instance.collection("users").doc(uid).get();

    if (!mounted) return;
    setState(() {
      dairyName = snap.data()?["dairyName"] ?? "My Dairy";
    });
  }

  // Save Slip as Image
  Future<File> _saveSlipAsImage() async {
    final Uint8List? bytes = await screenshotController.capture();
    final directory = await getApplicationDocumentsDirectory();

    final file = File(
      "${directory.path}/slip_${DateTime.now().millisecondsSinceEpoch}.png",
    );

    await file.writeAsBytes(bytes!);
    return file;
  }

  // Whatsapp Send
  Future<void> sendSlipToWhatsApp() async {
    String phone = widget.buyerPhone.replaceAll(RegExp(r'\D'), '');
    if (phone.startsWith('0')) phone = "92${phone.substring(1)}";

    final file = await _saveSlipAsImage();
    await Share.shareXFiles([XFile(file.path)]);

    Future.delayed(const Duration(milliseconds: 1800), () async {
      final url = "https://wa.me/$phone";
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.isEnglish ? "WhatsApp cannot open!" : "واٹس ایپ نہیں کھل رہا"),
          ),
        );
      }
    });
  }

  // ✅ SAVE SALE + AUTO PAYMENT (RECEIVED)
  Future<void> _saveSaleAndPayment() async {
    final price = double.tryParse(priceCtrl.text.trim());
    final litres = double.tryParse(litresCtrl.text.trim());

    if (price == null || litres == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.isEnglish ? "Enter valid numbers" : "صحیح نمبر درج کریں")),
      );
      return;
    }

    final total = price * litres;

    final ownerId = FirebaseAuth.instance.currentUser!.uid;
    final firestore = FirebaseFirestore.instance;

    final salesCol = firestore.collection('users').doc(ownerId).collection('sales');
    final paymentsCol = firestore.collection('users').doc(ownerId).collection('payments');

    final saleRef = salesCol.doc(); // generate id
    final paymentRef = paymentsCol.doc(); // generate id

    final now = Timestamp.now();

    final batch = firestore.batch();

    // sale
    batch.set(saleRef, {
      'buyerId': widget.buyerId,
      'buyerName': widget.buyerName,
      'buyerPhone': widget.buyerPhone,
      'pricePerLitre': price,
      'litres': litres,
      'total': total,
      'date': now,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // payment (received)
    batch.set(paymentRef, {
      'type': 'received',
      'status': 'pending',
      'amount': total,
      'partyId': widget.buyerId,
      'partyName': widget.buyerName,
      'linkedType': 'sale',
      'linkedId': saleRef.id,
      'date': now,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.isEnglish ? "Sale + Payment saved" : "فروخت اور ادائیگی محفوظ ہو گئی"),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEnglish ? "Create Slip" : "سلپ بنائیں",
          style: widget.isEnglish ? null : _urdu,
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Screenshot(
              controller: screenshotController,
              child: slipDesign(),
            ),
            const SizedBox(height: 25),
            inputFields(),
            const SizedBox(height: 18),

            // ✅ MAIN ACTIONS
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save),
                    label: Text(widget.isEnglish ? "Save Sale" : "محفوظ کریں",
                        style: widget.isEnglish ? null : _urdu),
                    onPressed: _saveSaleAndPayment,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: Image.asset(
                      "assets/images/whatsapp.png",
                      height: 22,
                      width: 22,
                      color: Colors.white,
                    ),
                    label: Text(widget.isEnglish ? "WhatsApp" : "واٹس ایپ",
                        style: widget.isEnglish ? null : _urdu),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: sendSlipToWhatsApp,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // SLIP UI
  Widget slipDesign() {
    final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
    final litres = double.tryParse(litresCtrl.text.trim()) ?? 0;
    final total = price * litres;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xff0061ff), Color(0xff60efff)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              dairyName,
              style: const TextStyle(
                fontSize: 26,
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              widget.isEnglish ? "Milk Payment Slip" : "دودھ ادائیگی سلپ",
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 16,
                fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
              ),
            ),
          ),
          const SizedBox(height: 15),
          Divider(color: Colors.white.withOpacity(0.6)),

          slipRow(widget.isEnglish ? "Buyer" : "خریدار", widget.buyerName),
          slipRow(widget.isEnglish ? "Phone" : "فون", widget.buyerPhone),
          slipRow(widget.isEnglish ? "Date" : "تاریخ", DateTime.now().toString().substring(0, 10)),
          slipRow(widget.isEnglish ? "Price / Litre" : "قیمت فی لیٹر", "Rs ${price.toStringAsFixed(0)}"),
          slipRow(widget.isEnglish ? "Quantity" : "مقدار", "${litres.toStringAsFixed(1)} L"),

          const SizedBox(height: 12),
          const Divider(color: Colors.white),

          slipRow(
            widget.isEnglish ? "TOTAL" : "کل",
            "Rs ${total.toStringAsFixed(0)}",
            isBold: true,
            fontSize: 22,
            color: Colors.yellowAccent,
          ),
        ],
      ),
    );
  }

  Widget slipRow(
    String title,
    String value, {
    bool isBold = false,
    double fontSize = 16,
    Color color = Colors.white,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white70,
              fontSize: fontSize,
              fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: fontSize,
              color: color,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
            ),
          ),
        ],
      ),
    );
  }

  Widget inputFields() {
    return Column(
      children: [
        TextField(
          controller: priceCtrl,
          decoration: InputDecoration(
            labelText: widget.isEnglish ? "Price Per Litre (Rs)" : "قیمت فی لیٹر (روپے)",
            border: const OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: litresCtrl,
          decoration: InputDecoration(
            labelText: widget.isEnglish ? "Quantity (Litres)" : "مقدار (لیٹر)",
            border: const OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }
}
