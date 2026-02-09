import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WorkerTasksScreen extends StatefulWidget {
  final bool isEnglish;
  final String dairyCode; // not used for now, kept for future compatibility

  const WorkerTasksScreen({
    super.key,
    required this.isEnglish,
    required this.dairyCode,
  });

  @override
  State<WorkerTasksScreen> createState() => _WorkerTasksScreenState();
}

class _WorkerTasksScreenState extends State<WorkerTasksScreen> {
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
        title: Text(widget.isEnglish ? 'My Tasks' : 'میرے کام'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('tasks')
            .where('workerId', isEqualTo: _workerId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                widget.isEnglish
                    ? 'Error loading tasks'
                    : 'کام لوڈ کرنے میں مسئلہ',
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Text(
                widget.isEnglish
                    ? 'No tasks assigned yet.'
                    : 'ابھی تک کوئی کام نہیں ملا۔',
              ),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final data = docs[i].data() as Map<String, dynamic>? ?? {};
              final title = (data['title'] ?? '').toString();
              final note = (data['note'] ?? '').toString();
              final status = (data['status'] ?? 'pending').toString();
              final isDone = status == 'done';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text(title),
                  subtitle: Text(note.isEmpty ? '-' : note),
                  trailing: IconButton(
                    icon: Icon(
                      isDone ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: isDone ? Colors.green : Colors.grey,
                    ),
                    onPressed: () {
                      _firestore
                          .collection('tasks')
                          .doc(docs[i].id)
                          .update({'status': isDone ? 'pending' : 'done'});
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
}
