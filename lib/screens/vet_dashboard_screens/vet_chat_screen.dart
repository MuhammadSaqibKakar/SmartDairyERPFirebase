import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class VetChatScreen extends StatefulWidget {
  final bool isEnglish;
  final String roomId;
  final String vetId;
  final String vetName;
  final String ownerId;
  final String ownerName;

  const VetChatScreen({
    super.key,
    required this.isEnglish,
    required this.roomId,
    required this.vetId,
    required this.vetName,
    required this.ownerId,
    required this.ownerName,
  });

  @override
  State<VetChatScreen> createState() => _VetChatScreenState();
}

class _VetChatScreenState extends State<VetChatScreen> {
  final _msgController = TextEditingController();
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  bool _sending = false;

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  CollectionReference get _roomRef =>
      _firestore.collection("chatRooms").doc(widget.roomId).collection("messages");

  DocumentReference get _roomDoc =>
      _firestore.collection("chatRooms").doc(widget.roomId);

  Future<void> _sendTextMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _sending = true);

    final msgData = {
      "senderId": user.uid,
      "senderName": widget.vetName,
      "receiverId": widget.ownerId,
      "text": text,
      "imageUrl": null,
      "voiceUrl": null,
      "timestamp": FieldValue.serverTimestamp(),
      "edited": false,
      "deleted": false,
      "status": "sent",
    };

    final msgRef = await _roomRef.add(msgData);

    // Update room summary
    await _roomDoc.set({
      "roomId": widget.roomId,
      "vetId": widget.vetId,
      "vetName": widget.vetName,
      "ownerId": widget.ownerId,
      "ownerName": widget.ownerName,
      "lastMessage": text,
      "lastMessageTime": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    setState(() {
      _sending = false;
      _msgController.clear();
    });
  }

  Future<void> _sendImage() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null) return;

    final file = File(picked.path);
    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _sending = true);

    final fileRef = FirebaseStorage.instance
        .ref()
        .child("chat_images")
        .child(widget.roomId)
        .child("${DateTime.now().millisecondsSinceEpoch}.jpg");

    await fileRef.putFile(file);
    final url = await fileRef.getDownloadURL();

    await _roomRef.add({
      "senderId": user.uid,
      "senderName": widget.vetName,
      "receiverId": widget.ownerId,
      "text": "",
      "imageUrl": url,
      "voiceUrl": null,
      "timestamp": FieldValue.serverTimestamp(),
      "edited": false,
      "deleted": false,
      "status": "sent",
    });

    await _roomDoc.set({
      "lastMessage": widget.isEnglish ? "Photo" : "تصویر",
      "lastMessageTime": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    setState(() => _sending = false);
  }

  void _onLongPressMessage(
      String messageId, Map<String, dynamic> data, bool isMine) {
    if (!isMine) return;

    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: Text(
                  widget.isEnglish ? "Edit Message" : "پیغام ایڈٹ کریں"),
              onTap: () {
                Navigator.pop(context);
                _editMessage(messageId, data);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: Text(
                widget.isEnglish
                    ? "Delete for everyone"
                    : "سب کیلئے حذف کریں",
              ),
              onTap: () async {
                Navigator.pop(context);
                await _roomRef.doc(messageId).update({
                  "deleted": true,
                  "text": "",
                  "imageUrl": null,
                  "voiceUrl": null,
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  void _editMessage(String messageId, Map<String, dynamic> data) {
    final existing = data['text']?.toString() ?? '';
    _msgController.text = existing;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          widget.isEnglish ? "Edit Message" : "پیغام میں ترمیم کریں",
        ),
        content: TextField(
          controller: _msgController,
          maxLines: 3,
        ),
        actions: [
          TextButton(
            child: Text(widget.isEnglish ? "Cancel" : "منسوخ"),
            onPressed: () => Navigator.pop(context),
          ),
          TextButton(
            child: Text(widget.isEnglish ? "Save" : "محفوظ کریں"),
            onPressed: () async {
              final newText = _msgController.text.trim();
              if (newText.isNotEmpty) {
                await _roomRef.doc(messageId).update({
                  "text": newText,
                  "edited": true,
                });

                await _roomDoc.set({
                  "lastMessage": newText,
                  "lastMessageTime": FieldValue.serverTimestamp(),
                }, SetOptions(merge: true));
              }
              _msgController.clear();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _sendVoiceStub() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEnglish
              ? "Voice recording requires integration with an audio plugin."
              : "وائس میسج کیلئے آڈیو پلگ ان سیٹ اپ درکار ہے۔",
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = _auth.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.ownerName),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _roomRef
                  .orderBy("timestamp", descending: true)
                  .snapshots(),
              builder: (_, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final m = docs[i];
                    final data =
                        m.data() as Map<String, dynamic>? ?? {};
                    final isMine = data['senderId'] == currentUid;
                    final deleted = data['deleted'] == true;
                    final text = data['text']?.toString() ?? '';
                    final imageUrl = data['imageUrl']?.toString();
                    final edited = data['edited'] == true;

                    Widget content;
                    if (deleted) {
                      content = Text(
                        widget.isEnglish
                            ? "Message deleted"
                            : "پیغام حذف ہوگیا",
                        style: const TextStyle(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey,
                        ),
                      );
                    } else if (imageUrl != null && imageUrl.isNotEmpty) {
                      content = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Image.network(imageUrl, height: 200),
                          if (text.isNotEmpty) const SizedBox(height: 4),
                          if (text.isNotEmpty) Text(text),
                        ],
                      );
                    } else {
                      content = Text(
                        edited ? "$text (edited)" : text,
                      );
                    }

                    return GestureDetector(
                      onLongPress: () =>
                          _onLongPressMessage(m.id, data, isMine),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        alignment: isMine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          constraints: BoxConstraints(
                            maxWidth:
                                MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            color: isMine
                                ? Colors.blue.shade100
                                : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: content,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // INPUT BAR
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.add_photo_alternate),
                  onPressed: _sending ? null : _sendImage,
                ),
                Expanded(
                  child: TextField(
                    controller: _msgController,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: widget.isEnglish
                          ? "Type a message..."
                          : "پیغام لکھیں...",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.mic),
                  onPressed: _sendVoiceStub,
                ),
                IconButton(
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send, color: Colors.blue),
                  onPressed: _sending ? null : _sendTextMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
