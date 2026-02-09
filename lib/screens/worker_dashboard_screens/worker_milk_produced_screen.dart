import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class WorkerMilkProducedScreen extends StatefulWidget {
  final String ownerId;
  final bool isEnglish;

  const WorkerMilkProducedScreen({
    super.key,
    required this.ownerId,
    required this.isEnglish,
  });

  @override
  State<WorkerMilkProducedScreen> createState() =>
      _WorkerMilkProducedScreenState();
}

class _WorkerMilkProducedScreenState extends State<WorkerMilkProducedScreen> {
  DateTime today = DateTime.now();

  String get _todayDocId =>
      '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

  bool get _isTodayLocked {
    final now = DateTime.now();
    return now.hour == 23 && now.minute >= 59;
  }

  CollectionReference<Map<String, dynamic>> get _animalsCol =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.ownerId)
          .collection('animals');

  DocumentReference<Map<String, dynamic>> get _todayMilkDoc =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.ownerId)
          .collection('milk_records')
          .doc(_todayDocId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEnglish ? 'Milk Entry (Today)' : 'آج کا دودھ اندراج',
          style: TextStyle(
            fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
          ),
        ),
        automaticallyImplyLeading: true,
      ),
      body: _isTodayLocked
          ? _lockedView()
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _animalsCol.orderBy('tag').snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final animals = snap.data!.docs.where((d) {
                  final status = (d['status'] ?? '').toString();
                  return status != 'Newborn' && status != 'Dead';
                }).toList();

                if (animals.isEmpty) {
                  return Center(
                    child: Text(
                      widget.isEnglish
                          ? 'No animals available'
                          : 'کوئی جانور دستیاب نہیں',
                      style: TextStyle(
                        fontFamily:
                            widget.isEnglish ? null : 'NotoNastaliq',
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: animals.length,
                  itemBuilder: (_, i) {
                    return _animalTile(animals[i]);
                  },
                );
              },
            ),
    );
  }

  // ================= LOCKED VIEW =================

  Widget _lockedView() {
    return Center(
      child: Text(
        widget.isEnglish
            ? 'Today is locked.\nYou can add milk again tomorrow.'
            : 'آج کا دن بند ہو چکا ہے\nکل دوبارہ دودھ درج کریں',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 16,
          color: Colors.grey,
          fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
        ),
      ),
    );
  }

  // ================= ANIMAL TILE =================

  Widget _animalTile(QueryDocumentSnapshot<Map<String, dynamic>> animal) {
    final animalId = animal.id;
    final tag = (animal['tag'] ?? '').toString();
    final type = (animal['type'] ?? '').toString();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          _todayMilkDoc.collection('animalEntries').doc(animalId).snapshots(),
      builder: (context, snap) {
        final data = snap.data?.data();
        final morning = (data?['morning'] ?? 0).toDouble();
        final evening = (data?['evening'] ?? 0).toDouble();

        return Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ListTile(
            title: Text('$tag ($type)'),
            subtitle: Text(
              widget.isEnglish
                  ? 'Morning: $morning L | Evening: $evening L'
                  : 'صبح: $morning لیٹر | شام: $evening لیٹر',
              style: TextStyle(
                fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
              ),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: () {
                _openEntrySheet(
                  animalId: animalId,
                  tag: tag,
                  type: type,
                  existingMorning: morning,
                  existingEvening: evening,
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ================= ENTRY SHEET =================

  void _openEntrySheet({
    required String animalId,
    required String tag,
    required String type,
    required double existingMorning,
    required double existingEvening,
  }) {
    final mCtrl = TextEditingController(
      text: existingMorning == 0 ? '' : existingMorning.toString(),
    );
    final eCtrl = TextEditingController(
      text: existingEvening == 0 ? '' : existingEvening.toString(),
    );
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: MediaQuery.of(context).viewInsets,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$tag ($type)',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: mCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText:
                        widget.isEnglish ? 'Morning (L)' : 'صبح (لیٹر)',
                  ),
                  validator: _numValidator,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: eCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText:
                        widget.isEnglish ? 'Evening (L)' : 'شام (لیٹر)',
                  ),
                  validator: _numValidator,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    final m = double.parse(mCtrl.text);
                    final e = double.parse(eCtrl.text);

                    await _todayMilkDoc
                        .collection('animalEntries')
                        .doc(animalId)
                        .set({
                      'animalId': animalId,
                      'tag': tag,
                      'type': type,
                      'morning': m,
                      'evening': e,
                      'total': m + e,
                    }, SetOptions(merge: true));

                    await _recomputeTotals();

                    if (mounted) Navigator.pop(context);
                  },
                  child: Text(widget.isEnglish ? 'Save' : 'محفوظ کریں'),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ================= TOTAL RECOMPUTE =================

  Future<void> _recomputeTotals() async {
    final snap = await _todayMilkDoc.collection('animalEntries').get();

    double sumM = 0;
    double sumE = 0;

    for (final d in snap.docs) {
      sumM += (d['morning'] ?? 0).toDouble();
      sumE += (d['evening'] ?? 0).toDouble();
    }

    await _todayMilkDoc.set({
      'date': Timestamp.fromDate(today),
      'morning': sumM,
      'evening': sumE,
      'total': sumM + sumE,
      'mode': 'animal',
    }, SetOptions(merge: true));
  }

  // ================= VALIDATOR =================

  String? _numValidator(String? v) {
    if (v == null || v.trim().isEmpty) {
      return widget.isEnglish ? 'Required' : 'لازمی ہے';
    }
    if (double.tryParse(v.trim()) == null) {
      return widget.isEnglish ? 'Invalid number' : 'غلط نمبر';
    }
    return null;
  }
}
