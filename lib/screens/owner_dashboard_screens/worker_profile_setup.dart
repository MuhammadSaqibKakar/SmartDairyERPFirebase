import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WorkerProfileSetupScreen extends StatefulWidget {
  final bool isEnglish;

  const WorkerProfileSetupScreen({super.key, required this.isEnglish});

  @override
  State<WorkerProfileSetupScreen> createState() => _WorkerProfileSetupScreenState();
}

class _WorkerProfileSetupScreenState extends State<WorkerProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();

  final name = TextEditingController();
  final phone = TextEditingController();

  String status = "Available";

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final isEnglish = widget.isEnglish;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEnglish ? "Complete Profile" : "پروفائل مکمل کریں"),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Text(
                isEnglish
                    ? "Enter your details so the dairy owner can manage tasks."
                    : "اپنی معلومات درج کریں تاکہ ڈیری اونر کام تفویض کر سکے۔",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: name,
                decoration: InputDecoration(
                  labelText: isEnglish ? "Full Name" : "پورا نام",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: isEnglish ? "Phone Number" : "فون نمبر",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField(
                initialValue: status,
                decoration: InputDecoration(
                  labelText: isEnglish ? "Status" : "سٹیٹس",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: ["Available", "On Leave"]
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) => setState(() => status = v!),
              ),

              const SizedBox(height: 30),

              ElevatedButton(
                onPressed: _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                ),
                child: Text(isEnglish ? "Save" : "محفوظ کریں"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    await _firestore.collection("users").doc(_auth.currentUser!.uid).update({
      "name": name.text.trim(),
      "phone": phone.text.trim(),
      "status": status,
    });

    Navigator.pop(context);
  }
}
