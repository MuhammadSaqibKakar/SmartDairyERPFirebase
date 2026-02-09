import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class WorkerAttendanceScreen extends StatefulWidget {
  final bool isEnglish;
  final String dairyCode; // not used for now

  const WorkerAttendanceScreen({
    super.key,
    required this.isEnglish,
    required this.dairyCode,
  });

  @override
  State<WorkerAttendanceScreen> createState() => _WorkerAttendanceScreenState();
}

class _WorkerAttendanceScreenState extends State<WorkerAttendanceScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  String? _workerId;
  String? _ownerId;
  bool _loadingOwner = true;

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

  Future<void> _markToday() async {
    if (_ownerId == null || _workerId == null) return;

    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final ref = _firestore
        .collection('attendance')
        .doc(_ownerId)
        .collection(_workerId!)
        .doc(today);

    await ref.set({
      'present': true,
      'timestamp': FieldValue.serverTimestamp(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEnglish
              ? "Today's attendance marked."
              : "آج کی حاضری لگ گئی۔",
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingOwner) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Worker not linked to any owner
    if (_ownerId == null || _workerId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isEnglish ? "Attendance" : "حاضری"),
        ),
        body: Center(
          child: Text(
            widget.isEnglish
                ? "No owner linked to this worker."
                : "یہ ورکر کسی مالک سے لنک نہیں ہے۔",
          ),
        ),
      );
    }

    final attendanceRef = _firestore
        .collection("attendance")
        .doc(_ownerId)
        .collection(_workerId!);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEnglish ? "Attendance" : "حاضری"),
      ),

      // BUTTON TO MARK TODAY PRESENT
      floatingActionButton: FloatingActionButton(
        onPressed: _markToday,
        child: const Icon(Icons.check),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: attendanceRef.snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          // Sort dates manually (newest on top)
          docs.sort((a, b) => b.id.compareTo(a.id));

          if (docs.isEmpty) {
            return Center(
              child: Text(
                widget.isEnglish
                    ? "No attendance records yet."
                    : "ابھی کوئی حاضری ریکارڈ نہیں ہے۔",
              ),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final date = docs[i].id;
              final data = docs[i].data() as Map<String, dynamic>? ?? {};
              final present = data['present'] == true;

              return Card(
                margin:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text(date),
                  trailing: Icon(
                    present ? Icons.check_circle : Icons.cancel,
                    color: present ? Colors.green : Colors.red,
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
