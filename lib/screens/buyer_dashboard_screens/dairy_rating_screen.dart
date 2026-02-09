import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DairyRatingScreen extends StatefulWidget {
  final String dairyId;
  final String dairyName;
  final bool isEnglish;

  const DairyRatingScreen({
    super.key,
    required this.dairyId,
    required this.dairyName,
    required this.isEnglish,
  });

  @override
  State<DairyRatingScreen> createState() => _DairyRatingScreenState();
}

class _DairyRatingScreenState extends State<DairyRatingScreen> {
  int rating = 5;
  final TextEditingController feedbackCtrl = TextEditingController();

  @override
  void dispose() {
    feedbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ratingsRef = FirebaseFirestore.instance
        .collection("ratings")
        .doc(widget.dairyId)
        .collection("all");

    final dairyRef =
        FirebaseFirestore.instance.collection("dairies").doc(widget.dairyId);

    // 1) Add rating document
    await ratingsRef.add({
      "stars": rating,
      "feedback": feedbackCtrl.text.trim(),
      "timestamp": FieldValue.serverTimestamp(),
    });

    // 2) Update average rating + totalRatings in dairies doc
    await FirebaseFirestore.instance.runTransaction((txn) async {
      final snap = await txn.get(dairyRef);
      final data = snap.data() ?? {};

      final double oldAvg =
          (data['rating'] ?? 0.0).toDouble();
      final int oldCount = (data['totalRatings'] ?? 0) as int;

      final int newCount = oldCount + 1;
      final double newAvg =
          ((oldAvg * oldCount) + rating) / newCount;

      txn.update(dairyRef, {
        "rating": newAvg,
        "totalRatings": newCount,
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEnglish
              ? "Rating Submitted"
              : "ریٹنگ جمع ہوگئی",
        ),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEnglish
              ? "Rate ${widget.dairyName}"
              : "${widget.dairyName} کی ریٹنگ",
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              widget.isEnglish
                  ? "Select Rating"
                  : "ریٹنگ منتخب کریں",
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                return IconButton(
                  icon: Icon(
                    Icons.star,
                    color: i < rating ? Colors.orange : Colors.grey,
                    size: 35,
                  ),
                  onPressed: () => setState(() => rating = i + 1),
                );
              }),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: feedbackCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: widget.isEnglish
                    ? "Write feedback..."
                    : "فیڈبیک لکھیں...",
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submit,
                child: Text(
                  widget.isEnglish
                      ? "Submit Rating"
                      : "جمع کریں",
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
