import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class VetProfileScreen extends StatefulWidget {
  final bool isEnglish;
  const VetProfileScreen({super.key, required this.isEnglish});

  @override
  State<VetProfileScreen> createState() => _VetProfileScreenState();
}

class _VetProfileScreenState extends State<VetProfileScreen> {
  final _feeController = TextEditingController();
  final _specialityController = TextEditingController();
  final _experienceController = TextEditingController();
  final _addressController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _hoursController = TextEditingController();

  double avgRating = 0.0;
  String vetName = "";
  String city = "";
  String phone = "";
  String? profileImageUrl;

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc =
        await FirebaseFirestore.instance.collection("users").doc(uid).get();
    final data = doc.data() ?? {};

    setState(() {
      vetName = data['name']?.toString() ?? '';
      city = data['city']?.toString() ?? '';
      phone = data['phone']?.toString() ?? '';

      _feeController.text = (data['fees'] ?? 0).toString();
      _specialityController.text = data['speciality']?.toString() ?? '';
      _experienceController.text = (data['experienceYears'] ?? '')
          .toString();
      _addressController.text = data['address']?.toString() ?? '';
      _whatsappController.text = data['whatsapp']?.toString() ?? phone;
      _hoursController.text = data['workingHours']?.toString() ?? '';
      avgRating = (data['rating'] ?? 0.0).toDouble();
      profileImageUrl = data['profileImage']?.toString();

      _loading = false;
    });
  }

  Future<void> _pickAndUploadImage() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);

    if (picked == null) return;

    final file = File(picked.path);
    final ref =
        FirebaseStorage.instance.ref().child('vet_profiles').child('$uid.jpg');

    await ref.putFile(file);
    final url = await ref.getDownloadURL();

    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'profileImage': url,
    });

    setState(() {
      profileImageUrl = url;
    });
  }

  Future<void> _saveProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance.collection("users").doc(uid).update({
      "fees": double.tryParse(_feeController.text) ?? 0,
      "speciality": _specialityController.text.trim(),
      "experienceYears": int.tryParse(_experienceController.text) ?? 0,
      "address": _addressController.text.trim(),
      "whatsapp": _whatsappController.text.trim(),
      "workingHours": _hoursController.text.trim(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEnglish
              ? "Profile updated"
              : "پروفائل اپ ڈیٹ ہوگئی",
        ),
      ),
    );
  }

  @override
  void dispose() {
    _feeController.dispose();
    _specialityController.dispose();
    _experienceController.dispose();
    _addressController.dispose();
    _whatsappController.dispose();
    _hoursController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.isEnglish ? "Vet Profile" : "ویٹ پروفائل"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Avatar
            GestureDetector(
              onTap: _pickAndUploadImage,
              child: CircleAvatar(
                radius: 50,
                backgroundImage: profileImageUrl != null
                    ? NetworkImage(profileImageUrl!)
                    : null,
                child: profileImageUrl == null
                    ? const Icon(Icons.person, size: 60)
                    : null,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              vetName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              "$city • $phone",
              style: const TextStyle(color: Colors.black54),
            ),

            const SizedBox(height: 12),

            Text(
              "${widget.isEnglish ? "Average Rating" : "اوسط ریٹنگ"}: ⭐ ${avgRating.toStringAsFixed(1)}",
              style: const TextStyle(fontSize: 18),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: _feeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: widget.isEnglish
                    ? "Consultation Fee (PKR)"
                    : "فیس (روپے)",
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _specialityController,
              decoration: InputDecoration(
                labelText: widget.isEnglish
                    ? "Speciality e.g. Dairy, Surgery"
                    : "مہارت",
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _experienceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: widget.isEnglish
                    ? "Experience (years)"
                    : "تجربہ (سال)",
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _addressController,
              decoration: InputDecoration(
                labelText: widget.isEnglish
                    ? "Clinic Address"
                    : "کلینک کا پتہ",
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _whatsappController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: widget.isEnglish
                    ? "WhatsApp Number"
                    : "واٹس ایپ نمبر",
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _hoursController,
              decoration: InputDecoration(
                labelText: widget.isEnglish
                    ? "Working Hours (e.g. Mon-Fri 9am–5pm)"
                    : "کام کے اوقات",
                border: const OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveProfile,
                child: Text(
                  widget.isEnglish ? "Save Profile" : "پروفائل محفوظ کریں",
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
