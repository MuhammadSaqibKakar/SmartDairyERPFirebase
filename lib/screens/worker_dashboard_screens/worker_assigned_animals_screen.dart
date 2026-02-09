import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WorkerAssignedAnimalsScreen extends StatefulWidget {
  final bool isEnglish;
  final String dairyCode; // not used for now

  const WorkerAssignedAnimalsScreen({
    super.key,
    required this.isEnglish,
    required this.dairyCode,
  });

  @override
  State<WorkerAssignedAnimalsScreen> createState() =>
      _WorkerAssignedAnimalsScreenState();
}

class _WorkerAssignedAnimalsScreenState
    extends State<WorkerAssignedAnimalsScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  String? _workerId;
  String? _ownerId;
  bool _loadingOwner = true;

  TextStyle get _urdu =>
      const TextStyle(fontFamily: "NotoNastaliq");

  @override
  void initState() {
    super.initState();
    _loadWorkerOwner();
  }

  Future<void> _loadWorkerOwner() async {
    final uid = _auth.currentUser!.uid;
    _workerId = uid;

    final doc = await _firestore.collection('users').doc(uid).get();
    final data = doc.data();

    setState(() {
      _ownerId = data?['ownerId']?.toString();
      _loadingOwner = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingOwner) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_ownerId == null || _workerId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            widget.isEnglish ? 'Assigned Animals' : 'تفویض شدہ جانور',
            style: widget.isEnglish ? null : _urdu,
          ),
        ),
        body: Center(
          child: Text(
            widget.isEnglish
                ? 'No owner linked to this worker.'
                : 'یہ ورکر کسی مالک سے لنک نہیں ہے۔',
            style: widget.isEnglish ? null : _urdu,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEnglish ? 'Assigned Animals' : 'تفویض شدہ جانور',
          style: widget.isEnglish ? null : _urdu,
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('users') // ✅ FIXED PATH
            .doc(_ownerId)
            .collection('animals')
            .where('assignedToWorkerId', isEqualTo: _workerId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return Center(
              child: Text(
                widget.isEnglish
                    ? 'No animals assigned to you.'
                    : 'آپ کو کوئی جانور تفویض نہیں کیا گیا۔',
                style: widget.isEnglish ? null : _urdu,
                textAlign: TextAlign.center,
              ),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final data = docs[i].data() as Map<String, dynamic>? ?? {};
              final tag = (data['tag'] ?? docs[i].id).toString();
              final breed = (data['breed'] ?? '').toString();
              final health = (data['health'] ?? '').toString();
              final type = (data['type'] ?? '').toString();

              return Card(
                margin:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: const Icon(Icons.pets, color: Colors.blue),
                  title: Text(
                    '$tag ${type.isNotEmpty ? "($type)" : ""}',
                    style: widget.isEnglish ? null : _urdu,
                  ),
                  subtitle: Text(
                    '${widget.isEnglish ? "Breed" : "نسل"}: ${breed.isEmpty ? "-" : breed}\n'
                    '${widget.isEnglish ? "Health" : "صحت"}: ${health.isEmpty ? "-" : health}',
                    style: widget.isEnglish ? null : _urdu,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
