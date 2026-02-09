import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class WorkerProfileScreen extends StatefulWidget {
  final bool isEnglish;
  const WorkerProfileScreen({super.key, required this.isEnglish});

  @override
  State<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends State<WorkerProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController name = TextEditingController();
  final TextEditingController phone = TextEditingController();
  final TextEditingController whatsapp = TextEditingController();
  final TextEditingController cnic = TextEditingController();

  bool loading = true;

  String? photoUrl;        // Stored URL
  File? pickedImageFile;   // Local file

  @override
  void initState() {
    super.initState();
    loadProfile();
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

  // ---------------- PICK IMAGE ----------------
  Future<void> pickImage() async {
    final ImagePicker picker = ImagePicker();

    final XFile? img = await picker.pickImage(source: ImageSource.gallery);

    if (img != null) {
      setState(() {
        pickedImageFile = File(img.path);
      });
    }
  }

  // ---------------- UPLOAD IMAGE ----------------
  Future<String?> uploadImage(String uid) async {
    if (pickedImageFile == null) return photoUrl;

    final ref =
        FirebaseStorage.instance.ref().child("worker_profiles/$uid.jpg");

    await ref.putFile(pickedImageFile!);

    return await ref.getDownloadURL();
  }

  // ---------------- SAVE PROFILE ----------------
  Future<void> saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final uid = FirebaseAuth.instance.currentUser!.uid;

    final uploadedUrl = await uploadImage(uid);

    await FirebaseFirestore.instance.collection("users").doc(uid).update({
      "name": name.text.trim(),
      "phone": phone.text.trim(),
      "whatsapp": whatsapp.text.trim(),
      "cnic": cnic.text.trim(),
      "photoUrl": uploadedUrl,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEnglish
              ? "Profile updated successfully"
              : "پروفائل کامیابی سے اپ ڈیٹ ہو گئی",
        ),
      ),
    );

    Navigator.pop(context);
  }

  // ---------------- INPUT DECORATIONS ----------------

  InputDecoration _input({
    required String label,
    required IconData icon,
  }) {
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

  // ---------------- CNIC FORMATTER ----------------
  void _formatCNIC(String value) {
    // Remove everything except digits
    String digits = value.replaceAll(RegExp(r'[^0-9]'), '');

    String formatted = "";
    if (digits.length > 5) {
      formatted += digits.substring(0, 5) + "-";
      if (digits.length > 12) {
        formatted += digits.substring(5, 12) + "-" + digits.substring(12, digits.length);
      } else if (digits.length > 5) {
        formatted += digits.substring(5, digits.length);
      }
    } else {
      formatted = digits;
    }

    cnic.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  // ------------------- UI -------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEnglish ? "My Profile" : "میری پروفائل"),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),

      backgroundColor: const Color(0xfff3f6fd),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // ---------------- PROFILE PHOTO ----------------
                    GestureDetector(
                      onTap: pickImage,
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 55,
                            backgroundColor: Colors.grey.shade300,
                            backgroundImage: pickedImageFile != null
                                ? FileImage(pickedImageFile!)
                                : (photoUrl != null
                                        ? NetworkImage(photoUrl!)
                                        : const AssetImage("assets/images/default_user.png"))
                                    as ImageProvider,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.isEnglish
                                ? "Tap to change photo"
                                : "تصویر تبدیل کرنے کے لیے دبائیں",
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    // NAME
                    TextFormField(
                      controller: name,
                      decoration: _input(
                        label: widget.isEnglish ? "Full Name" : "پورا نام",
                        icon: Icons.person,
                      ),
                      validator: (v) =>
                          v!.isEmpty ? (widget.isEnglish ? "Enter name" : "نام درج کریں") : null,
                    ),

                    const SizedBox(height: 16),

                    // PHONE
                    TextFormField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      decoration: _input(
                        label: widget.isEnglish ? "Phone Number" : "فون نمبر",
                        icon: Icons.phone,
                      ),
                      validator: (v) => v!.isEmpty
                          ? (widget.isEnglish ? "Enter phone number" : "فون نمبر درج کریں")
                          : null,
                    ),

                    const SizedBox(height: 16),

                    // WHATSAPP
                    TextFormField(
                      controller: whatsapp,
                      keyboardType: TextInputType.phone,
                      decoration: _whatsappInput(
                        widget.isEnglish ? "WhatsApp Number" : "واٹس ایپ نمبر",
                      ),
                      validator: (v) => v!.isEmpty
                          ? (widget.isEnglish ? "Enter WhatsApp number" : "واٹس ایپ نمبر درج کریں")
                          : null,
                    ),

                    const SizedBox(height: 16),

                    // CNIC
                    TextFormField(
                      controller: cnic,
                      keyboardType: TextInputType.number,
                      onChanged: _formatCNIC,
                      decoration: _input(
                        label: widget.isEnglish ? "CNIC Number" : "شناختی کارڈ نمبر",
                        icon: Icons.credit_card,
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return widget.isEnglish
                              ? "Enter CNIC"
                              : "شناختی کارڈ نمبر درج کریں";
                        }
                        if (v.length < 15) {
                          return widget.isEnglish
                              ? "Enter valid CNIC"
                              : "درست CNIC درج کریں";
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 30),

                    // SAVE BUTTON
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: saveProfile,
                        child: Text(
                          widget.isEnglish ? "Save Profile" : "پروفائل محفوظ کریں",
                          style: const TextStyle(fontSize: 18),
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
