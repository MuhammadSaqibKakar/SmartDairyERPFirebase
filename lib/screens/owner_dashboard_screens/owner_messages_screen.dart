import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'owner_chat_screen.dart';

class OwnerMessagesScreen extends StatelessWidget {
  final bool isEnglish;
  const OwnerMessagesScreen({super.key, required this.isEnglish});

  @override
  Widget build(BuildContext context) {
    final ownerId = FirebaseAuth.instance.currentUser!.uid;

    final rooms = FirebaseFirestore.instance
        .collection('chatRooms')
        .where('ownerId', isEqualTo: ownerId);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEnglish ? 'Messages' : 'پیغامات'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: rooms.snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data!.docs;

          if (docs.isEmpty) {
            return Center(
              child: Text(
                isEnglish ? 'No messages yet.' : 'ابھی کوئی پیغام نہیں۔',
              ),
            );
          }

          docs.sort((a, b) {
            final ta = (a['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime(2000);
            final tb = (b['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime(2000);
            return tb.compareTo(ta);
          });

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = docs[i];
              final data = d.data() as Map<String, dynamic>;

              final vetName = data['vetName'] ?? 'Vet';
              final lastMessage = data['lastMessage'] ?? '';
              final lastTime = data['lastMessageTime'] as Timestamp?;

              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.medical_services)),
                title: Text(vetName),
                subtitle: Text(
                  lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: lastTime == null
                    ? null
                    : Text(
                        TimeOfDay.fromDateTime(lastTime.toDate())
                            .format(context),
                        style: const TextStyle(color: Colors.grey),
                      ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OwnerChatScreen(
                        roomId: d.id,
                        vetName: vetName,
                        isEnglish: isEnglish,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
