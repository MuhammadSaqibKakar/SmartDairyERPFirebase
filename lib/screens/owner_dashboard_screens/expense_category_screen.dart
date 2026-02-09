import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseCategoryScreen extends StatefulWidget {
  final bool isEnglish;
  final String ownerId;
  final Map<String, dynamic> category;

  const ExpenseCategoryScreen({
    super.key,
    required this.isEnglish,
    required this.ownerId,
    required this.category,
  });

  @override
  State<ExpenseCategoryScreen> createState() =>
      _ExpenseCategoryScreenState();
}

class _ExpenseCategoryScreenState extends State<ExpenseCategoryScreen> {
  final _firestore = FirebaseFirestore.instance;

  TextStyle get _urdu =>
      const TextStyle(fontFamily: 'NotoNastaliq');

  String get _catKey => widget.category['key'];
  String get _catEn => widget.category['en'];
  String get _catUr => widget.category['ur'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEnglish ? _catEn : _catUr,
          style: widget.isEnglish ? null : _urdu,
        ),
      ),

      /// ➕ Add ONLY inside category
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddEditSheet(),
        child: const Icon(Icons.add),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('users')
            .doc(widget.ownerId)
            .collection('expenses')
            .where('category', isEqualTo: _catKey)
            .snapshots(), // ❌ no orderBy → no index issue
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                widget.isEnglish
                    ? 'Something went wrong'
                    : 'کچھ غلط ہو گیا',
                style: widget.isEnglish ? null : _urdu,
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Text(
                widget.isEnglish
                    ? 'No expenses yet'
                    : 'ابھی تک کوئی اخراجات نہیں',
                style: widget.isEnglish ? null : _urdu,
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = docs[i];
              final data = d.data() as Map<String, dynamic>;
              return _expenseCard(d.id, data);
            },
          );
        },
      ),
    );
  }

  // ===================== EXPENSE CARD =====================

  Widget _expenseCard(String id, Map<String, dynamic> data) {
    final amount = data['amount'] ?? 0;

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// TITLE
            Text(
              (data['title'] ?? '').toString(),
              style: widget.isEnglish
                  ? const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    )
                  : _urdu,
            ),

            const SizedBox(height: 6),

            /// NOTE
            if ((data['note'] ?? '').toString().isNotEmpty)
              Text(
                (data['note'] ?? '').toString(),
                style: widget.isEnglish ? null : _urdu,
              ),

            const SizedBox(height: 14),

            /// AMOUNT + ACTIONS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Rs ${amount is int ? amount : amount.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon:
                          const Icon(Icons.edit, color: Colors.orange),
                      onPressed: () =>
                          _openAddEditSheet(id: id, oldData: data),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        await _firestore
                            .collection('users')
                            .doc(widget.ownerId)
                            .collection('expenses')
                            .doc(id)
                            .delete();
                      },
                    ),
                  ],
                )
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ===================== ADD / EDIT =====================

  void _openAddEditSheet({String? id, Map<String, dynamic>? oldData}) {
    final titleCtrl =
        TextEditingController(text: oldData?['title'] ?? '');
    final amountCtrl = TextEditingController(
      text: oldData == null
          ? ''
          : (oldData['amount'] is int
              ? oldData['amount'].toString()
              : (oldData['amount'] as double).toStringAsFixed(0)),
    );
    final noteCtrl =
        TextEditingController(text: oldData?['note'] ?? '');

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
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.isEnglish ? 'Add Expense' : 'اخراجات شامل کریں',
                style: widget.isEnglish
                    ? const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)
                    : _urdu,
              ),

              TextFormField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText:
                      widget.isEnglish ? 'Title' : 'عنوان',
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),

              TextFormField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: false),
                decoration: InputDecoration(
                  labelText:
                      widget.isEnglish ? 'Amount' : 'رقم',
                ),
                validator: (v) =>
                    int.tryParse(v ?? '') == null ? 'Invalid' : null,
              ),

              TextFormField(
                controller: noteCtrl,
                decoration: InputDecoration(
                  labelText:
                      widget.isEnglish ? 'Note' : 'تفصیل',
                ),
              ),

              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;

                  await _firestore
                      .collection('users')
                      .doc(widget.ownerId)
                      .collection('expenses')
                      .doc(id)
                      .set({
                    'category': _catKey,
                    'title': titleCtrl.text.trim(),
                    'amount': int.parse(amountCtrl.text.trim()),
                    'note': noteCtrl.text.trim(),
                    'date': Timestamp.now(),
                  }, SetOptions(merge: true));

                  if (mounted) Navigator.pop(context);
                },
                child:
                    Text(widget.isEnglish ? 'Save' : 'محفوظ کریں'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
