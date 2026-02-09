import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WorkerAlertsScreen extends StatefulWidget {
  final bool isEnglish;
  final String dairyCode; // not used for now

  const WorkerAlertsScreen({
    super.key,
    required this.isEnglish,
    required this.dairyCode,
  });

  @override
  State<WorkerAlertsScreen> createState() => _WorkerAlertsScreenState();
}

class _WorkerAlertsScreenState extends State<WorkerAlertsScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  late final String _workerId;

  @override
  void initState() {
    super.initState();
    _workerId = _auth.currentUser!.uid;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEnglish ? 'Alerts' : 'الرٹس'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('alerts')
            .where('workerId', isEqualTo: _workerId)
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
                    ? 'No alerts for now.'
                    : 'اس وقت کوئی الرٹس نہیں۔',
              ),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final data = docs[i].data() as Map<String, dynamic>? ?? {};
              final title = (data['title'] ?? 'Alert').toString();
              final msg = (data['message'] ?? '').toString();

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.notifications),
                  title: Text(title),
                  subtitle: Text(msg),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
