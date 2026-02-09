import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class OwnerDairyProfileScreen extends StatefulWidget {
  final bool isEnglish;

  const OwnerDairyProfileScreen({super.key, required this.isEnglish});

  @override
  State<OwnerDairyProfileScreen> createState() =>
      _OwnerDairyProfileScreenState();
}

class _OwnerDairyProfileScreenState extends State<OwnerDairyProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _whatsAppCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _availableMilkCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String? _photoUrl;

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _loadDairy();
  }

  Future<void> _loadDairy() async {
    final uid = _auth.currentUser!.uid;

    final dairyDoc = await _firestore.collection('dairies').doc(uid).get();
    final userDoc = await _firestore.collection('users').doc(uid).get();

    final dairyData = dairyDoc.data() ?? {};
    final userData = userDoc.data() ?? {};

    _nameCtrl.text = dairyData['name'] ?? userData['dairyName'] ?? '';
    _phoneCtrl.text = dairyData['phone'] ?? userData['phone'] ?? '';
    _whatsAppCtrl.text = dairyData['whatsapp'] ?? '';
    _cityCtrl.text = dairyData['city'] ?? userData['city'] ?? '';
    _addressCtrl.text = dairyData['address'] ?? '';
    _priceCtrl.text = dairyData['price']?.toString() ?? '';
    _availableMilkCtrl.text = dairyData['milkAvailable']?.toString() ?? '';
    _descriptionCtrl.text = dairyData['description'] ?? '';
    _photoUrl = dairyData['photoUrl'];

    setState(() => _loading = false);
  }

  // -----------------------------------------------------
  // IMAGE PICK + UPLOAD
  // -----------------------------------------------------
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);

    if (picked == null) return;

    final uid = _auth.currentUser!.uid;
    final file = File(picked.path);

    setState(() => _saving = true);

    try {
      final ref =
          FirebaseStorage.instance.ref().child('dairy_photos/$uid.jpg');

      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      setState(() {
        _photoUrl = url;
      });

      await _firestore.collection('dairies').doc(uid).set(
        {'photoUrl': url},
        SetOptions(merge: true),
      );

      _showSnack(
          widget.isEnglish ? 'Photo updated!' : 'تصویر اپ ڈیٹ ہوگئی');
    } on FirebaseException catch (e) {
      _showSnack("Upload error: ${e.message}");
    } catch (e) {
      _showSnack("Error: $e");
    } finally {
      setState(() => _saving = false);
    }
  }

  // -----------------------------------------------------
  // SAVE PROFILE
  // -----------------------------------------------------
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final uid = _auth.currentUser!.uid;

    final userDoc = await _firestore.collection('users').doc(uid).get();
    final userData = userDoc.data() ?? {};
    final dairyCode = userData['dairyCode'] ?? '';

    try {
      await _firestore.collection('dairies').doc(uid).set({
        'ownerId': uid,
        'dairyCode': dairyCode,
        'name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'whatsapp': _whatsAppCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'price': double.tryParse(_priceCtrl.text.trim()) ?? 0,
        'milkAvailable':
            double.tryParse(_availableMilkCtrl.text.trim()) ?? 0,
        'description': _descriptionCtrl.text.trim(),
        'photoUrl': _photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _showSnack(widget.isEnglish
          ? 'Dairy profile saved!'
          : 'ڈیری پروفائل محفوظ ہوگیا');
    } catch (e) {
      _showSnack("Error: $e");
    } finally {
      setState(() => _saving = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _whatsAppCtrl.dispose();
    _cityCtrl.dispose();
    _addressCtrl.dispose();
    _priceCtrl.dispose();
    _availableMilkCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  // -----------------------------------------------------
  // UI
  // -----------------------------------------------------
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEnglish
            ? 'My Dairy Profile'
            : 'میری ڈیری پروفائل'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // PHOTO
            GestureDetector(
              onTap: _pickImage,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.grey.shade200,
                    backgroundImage: (_photoUrl != null &&
                            _photoUrl!.startsWith("http"))
                        ? NetworkImage(_photoUrl!)
                        : null,
                    child: (_photoUrl == null ||
                            !_photoUrl!.startsWith("http"))
                        ? const Icon(Icons.store,
                            size: 55, color: Colors.grey)
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.isEnglish
                        ? 'Tap to change photo'
                        : 'تصویر بدلنے کے لیے ٹیپ کریں',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // FORM
            Form(
              key: _formKey,
              child: Column(
                children: [
                  _input(
                    _nameCtrl,
                    Icons.store,
                    widget.isEnglish ? "Dairy Name" : "ڈیری کا نام",
                  ),
                  _input(
                    _phoneCtrl,
                    Icons.phone,
                    widget.isEnglish ? "Phone Number" : "فون نمبر",
                    keyboard: TextInputType.phone,
                  ),

                  // ✅ SPECIAL FIELD WITH WHATSAPP PNG ICON
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: _whatsAppCtrl,
                      keyboardType: TextInputType.phone,
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                      decoration: InputDecoration(
                        labelText: widget.isEnglish
                            ? 'WhatsApp Number (92...)'
                            : 'واٹس ایپ نمبر (92...)',
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Image.asset(
                            'assets/images/whatsapp.png',
                            width: 22,
                            height: 22,
                            fit: BoxFit.contain,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  _input(
                    _cityCtrl,
                    Icons.location_city,
                    widget.isEnglish ? "City" : "شہر",
                  ),
                  _input(
                    _addressCtrl,
                    Icons.home,
                    widget.isEnglish ? "Full Address" : "مکمل پتہ",
                  ),

                 Row(
  children: [
    Expanded(
      child: TextFormField(
        controller: _priceCtrl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: widget.isEnglish
              ? "Price / Liter"
              : "قیمت فی لیٹر",
          prefixText: "PKR  ",
          prefixStyle: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.green.shade700,
            fontSize: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    ),

    const SizedBox(width: 10),

    Expanded(
      child: _input(
        _availableMilkCtrl,
        Icons.local_drink,
        widget.isEnglish
            ? "Available (L)"
            : "دستیاب (لیٹر)",
        keyboard: TextInputType.number,
      ),
    ),
  ],
),


                  _input(
                    _descriptionCtrl,
                    Icons.description,
                    widget.isEnglish
                        ? "Short Description"
                        : "مختصر تفصیل",
                    maxLines: 3,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _saveProfile,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.isEnglish
                        ? "Save Profile"
                        : "پروفائل محفوظ کریں"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------
  // REUSABLE FIELD
  // -----------------------------------------------------
  Widget _input(
    TextEditingController c,
    IconData icon,
    String label, {
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: keyboard,
        maxLines: maxLines,
        validator: (v) =>
            v == null || v.trim().isEmpty ? 'Required' : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
