import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'slip_form_screen.dart';

class SlipsContactsScreen extends StatefulWidget {
  final bool isEnglish;
  const SlipsContactsScreen({super.key, required this.isEnglish});

  @override
  State<SlipsContactsScreen> createState() => _SlipsContactsScreenState();
}

class _SlipsContactsScreenState extends State<SlipsContactsScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  String get ownerId => _auth.currentUser!.uid;

  TextStyle get _urdu => const TextStyle(fontFamily: 'NotoNastaliq');

  CollectionReference<Map<String, dynamic>> get _buyersCol => _firestore
      .collection('users')
      .doc(ownerId)
      .collection('buyers');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEnglish ? "Milk Buyers" : "دودھ خریدار",
          style: widget.isEnglish ? null : _urdu,
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.blue),
            onPressed: () => _openAddBuyerSheet(),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _buyersCol.orderBy('name').snapshots(),
        builder: (_, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(widget.isEnglish ? "Error loading buyers" : "خریدار لوڈ نہیں ہو رہے"),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Text(
                widget.isEnglish
                    ? "No buyers added.\nTap + to add one."
                    : "کوئی خریدار موجود نہیں۔\nنیا شامل کرنے کیلئے + دبائیں۔",
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: widget.isEnglish ? null : 'NotoNastaliq'),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final doc = docs[i];
              final data = doc.data();
              final name = (data['name'] ?? '').toString();
              final phone = (data['phone'] ?? '').toString();

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.06),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    leading: CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.blue.withOpacity(.12),
                      child: const Icon(Icons.person, color: Colors.blue),
                    ),
                    title: Text(name, style: widget.isEnglish ? null : _urdu),
                    subtitle: Text(phone, style: widget.isEnglish ? null : _urdu),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == "edit") {
                          _openAddBuyerSheet(editDoc: doc);
                        } else if (value == "delete") {
                          _deleteBuyer(doc.id);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: "edit",
                          child: Text(widget.isEnglish ? "Edit" : "ترمیم",
                              style: widget.isEnglish ? null : _urdu),
                        ),
                        PopupMenuItem(
                          value: "delete",
                          child: Text(
                            widget.isEnglish ? "Delete" : "حذف کریں",
                            style: TextStyle(color: Colors.red, fontFamily: widget.isEnglish ? null : 'NotoNastaliq'),
                          ),
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SlipFormScreen(
                            isEnglish: widget.isEnglish,
                            buyerId: doc.id,
                            buyerName: name,
                            buyerPhone: phone,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ===================== ADD / EDIT BUYER (BEAUTIFUL SHEET) =====================

  void _openAddBuyerSheet({QueryDocumentSnapshot<Map<String, dynamic>>? editDoc}) {
    if (editDoc != null) {
      final d = editDoc.data();
      _nameController.text = (d['name'] ?? '').toString();
      _phoneController.text = (d['phone'] ?? '').toString();
    } else {
      _nameController.clear();
      _phoneController.clear();
    }

    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 18,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                editDoc == null
                    ? (widget.isEnglish ? "Add Buyer" : "خریدار شامل کریں")
                    : (widget.isEnglish ? "Edit Buyer" : "خریدار کی ترمیم"),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: widget.isEnglish ? "Name" : "نام",
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return widget.isEnglish ? "Required" : "لازمی ہے";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: widget.isEnglish ? "Phone (92...)" : "فون (92...)",
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
                keyboardType: TextInputType.phone,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return widget.isEnglish ? "Required" : "لازمی ہے";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    final name = _nameController.text.trim();
                    final phone = _phoneController.text.trim();

                    if (editDoc == null) {
                      await _buyersCol.add({
                        'name': name,
                        'phone': phone,
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                    } else {
                      await editDoc.reference.update({
                        'name': name,
                        'phone': phone,
                      });
                    }

                    if (mounted) Navigator.pop(context);
                  },
                  child: Text(
                    widget.isEnglish ? "Save" : "محفوظ کریں",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteBuyer(String id) async {
    await _buyersCol.doc(id).delete();
  }
}
