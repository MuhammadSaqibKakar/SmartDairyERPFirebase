import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class BuyerProfileScreen extends StatefulWidget {
  final bool isEnglish;
  const BuyerProfileScreen({super.key, required this.isEnglish});

  @override
  State<BuyerProfileScreen> createState() => _BuyerProfileScreenState();
}

class _BuyerProfileScreenState extends State<BuyerProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController name = TextEditingController();
  final TextEditingController phone = TextEditingController();
  final TextEditingController whatsapp = TextEditingController();
  final TextEditingController cnic = TextEditingController();

  bool loading = true;

  String? photoUrl;
  File? pickedImageFile;

  double totalLitres = 0;
  double totalAmount = 0;
  List<Map<String, dynamic>> purchaseHistory = [];

  @override
  void initState() {
    super.initState();
    loadProfile();
    loadPurchaseStats();
  }

  // ---------------- LOAD PROFILE ----------------
  Future<void> loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc =
        await FirebaseFirestore.instance.collection("users").doc(uid).get();
    final data = doc.data() ?? {};

    name.text = data["name"] ?? "";
    phone.text = data["phone"] ?? "";
    whatsapp.text = data["whatsapp"] ?? "";
    cnic.text = data["cnic"] ?? "";
    photoUrl = data["photoUrl"];

    setState(() => loading = false);
  }

  // ---------------- LOAD PURCHASE HISTORY ----------------
  Future<void> loadPurchaseStats() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final snap = await FirebaseFirestore.instance
        .collection("buyers")
        .doc(uid)
        .collection("purchases")
        .orderBy("timestamp", descending: true)
        .get();

    totalLitres = 0;
    totalAmount = 0;
    purchaseHistory.clear();

    for (var doc in snap.docs) {
      final d = doc.data();

      double litres = (d["litres"] ?? 0).toDouble();
      double price = (d["price"] ?? 0).toDouble();
      double total = litres * price;

      totalLitres += litres;
      totalAmount += total;

      purchaseHistory.add({
        "dairyName": d["dairyName"],
        "litres": litres,
        "price": price,
        "total": total,
        "date": d["timestamp"],
      });
    }

    setState(() {});
  }

  // ---------------- PICK IMAGE ----------------
  Future<void> pickImage() async {
    final picker = ImagePicker();
    final XFile? img = await picker.pickImage(source: ImageSource.gallery);

    if (img != null) {
      setState(() => pickedImageFile = File(img.path));
    }
  }

  // ---------------- UPLOAD IMAGE ----------------
  Future<String?> uploadImage(String uid) async {
    if (pickedImageFile == null) return photoUrl;

    final ref =
        FirebaseStorage.instance.ref().child("buyer_profiles/$uid.jpg");

    await ref.putFile(pickedImageFile!);
    return await ref.getDownloadURL();
  }

  // ---------------- FORMAT CNIC ----------------
  void _formatCNIC(String value) {
    String digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    String out = "";

    if (digits.length > 5) {
      out += digits.substring(0, 5) + "-";
      if (digits.length > 12) {
        out += digits.substring(5, 12) + "-" + digits.substring(12);
      } else if (digits.length > 5) {
        out += digits.substring(5);
      }
    } else {
      out = digits;
    }

    cnic.value = TextEditingValue(
      text: out,
      selection: TextSelection.collapsed(offset: out.length),
    );
  }

  // ---------------- SAVE PROFILE ----------------
  Future<void> saveProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final url = await uploadImage(uid);

    await FirebaseFirestore.instance.collection("users").doc(uid).update({
      "name": name.text.trim(),
      "phone": phone.text.trim(),
      "whatsapp": whatsapp.text.trim(),
      "cnic": cnic.text.trim(),
      "photoUrl": url,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEnglish ? "Profile Updated!" : "پروفائل اپ ڈیٹ ہوگئی!",
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff3f6fd),
      appBar: AppBar(
        title: Text(widget.isEnglish ? "My Profile" : "میری پروفائل"),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // ---------------- PHOTO ----------------
                  GestureDetector(
                    onTap: pickImage,
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundColor: Colors.grey.shade300,
                          backgroundImage: pickedImageFile != null
                              ? FileImage(pickedImageFile!)
                              : (photoUrl != null
                                  ? NetworkImage(photoUrl!)
                                  : const AssetImage(
                                          "assets/images/default_user.png")
                                      as ImageProvider),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.isEnglish
                              ? "Tap to change photo"
                              : "تصویر تبدیل کریں",
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  // ---------------- FORM ----------------
                  TextFormField(
                    controller: name,
                    decoration: _input(
                      widget.isEnglish ? "Full Name" : "پورا نام",
                      Icons.person,
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: _input(
                      widget.isEnglish ? "Phone Number" : "فون نمبر",
                      Icons.phone,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // WHATSAPP WITH PNG ICON
                  TextFormField(
                    controller: whatsapp,
                    keyboardType: TextInputType.phone,
                    decoration: _whatsappInput(
                      widget.isEnglish ? "WhatsApp Number" : "واٹس ایپ نمبر",
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: cnic,
                    keyboardType: TextInputType.number,
                    onChanged: _formatCNIC,
                    decoration: _input(
                      widget.isEnglish ? "CNIC Number" : "شناختی کارڈ نمبر",
                      Icons.credit_card,
                    ),
                  ),

                  const SizedBox(height: 25),

                  // ---------------- STATS ----------------
                  _statCard(),

                  const SizedBox(height: 25),

                  // ---------------- HISTORY ----------------
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.isEnglish
                          ? "Purchase History"
                          : "خریداری کی تاریخ",
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  ...purchaseHistory.map((e) => _historyTile(e)).toList(),

                  const SizedBox(height: 40),

                  ElevatedButton(
                    onPressed: saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      widget.isEnglish ? "Save Profile" : "محفوظ کریں",
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  // ---------------- DECOR INPUT ----------------
  InputDecoration _input(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  // SPECIAL WHATSAPP INPUT WITH PNG ICON
  InputDecoration _whatsappInput(String label) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Padding(
        padding: const EdgeInsets.all(10),
        child: Image.asset(
          "assets/images/whatsapp.png",
          height: 22,
          width: 22,
        ),
      ),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  // ---------------- STATS CARD ----------------
  Widget _statCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: Column(
        children: [
          Text(
            "Total Milk Bought: $totalLitres L",
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 6),
          Text(
            "Total Spent: Rs $totalAmount",
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- HISTORY TILE ----------------
  Widget _historyTile(Map<String, dynamic> e) {
    DateTime dt = (e["date"] as Timestamp).toDate();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            e["dairyName"],
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text("Litres: ${e["litres"]}"),
          Text("Price per Litre: Rs ${e["price"]}"),
          Text("Total: Rs ${e["total"]}"),
          Text("Date: ${dt.day}-${dt.month}-${dt.year}"),
        ],
      ),
    );
  }
}
