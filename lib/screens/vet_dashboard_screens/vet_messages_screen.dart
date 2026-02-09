import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'vet_chat_screen.dart';

class VetMessagesScreen extends StatelessWidget {
  final bool isEnglish;
  const VetMessagesScreen({super.key, required this.isEnglish});

  @override
  Widget build(BuildContext context) {
    final vetId = FirebaseAuth.instance.currentUser!.uid;

    final roomsQuery = FirebaseFirestore.instance
        .collection('chatRooms')
        .where('vetId', isEqualTo: vetId);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEnglish ? 'Messages' : 'پیغامات'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: roomsQuery.snapshots(),
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(
              child: Text(isEnglish
                  ? 'Failed to load messages'
                  : 'پیغامات لوڈ نہیں ہو سکے'),
            );
          }

          final docs = snap.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Text(isEnglish
                  ? 'No messages yet.'
                  : 'ابھی کوئی پیغام نہیں۔'),
            );
          }

          // client-side sort
          docs.sort((a, b) {
            final ta =
                (a['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime(2000);
            final tb =
                (b['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime(2000);
            return tb.compareTo(ta);
          });

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = docs[i];
              final data = d.data() as Map<String, dynamic>;

              final ownerName = data['ownerName'] ?? 'Owner';
              final lastMessage = data['lastMessage'] ?? '';
              final ts = data['lastMessageTime'] as Timestamp?;
              final timeText = ts == null
                  ? ''
                  : TimeOfDay.fromDateTime(ts.toDate()).format(context);

              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(ownerName),
                subtitle: Text(
                  lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing:
                    Text(timeText, style: const TextStyle(color: Colors.grey)),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VetChatScreen(
                        isEnglish: isEnglish,
                        roomId: d.id,
                        vetId: vetId,
                        vetName: data['vetName'] ?? '',
                        ownerId: data['ownerId'] ?? '',
                        ownerName: ownerName,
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
