import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'slips_contacts_screen.dart';

class PaymentsScreen extends StatefulWidget {
  final bool isEnglish;
  const PaymentsScreen({super.key, required this.isEnglish});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get ownerId => _auth.currentUser!.uid;

  TextStyle get _urdu => const TextStyle(fontFamily: 'NotoNastaliq');

  // =====================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEnglish ? 'Payments' : 'ادائیگیاں',
          style: widget.isEnglish ? null : _urdu,
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        onPressed: _openAddPaymentSheet,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('users')
            .doc(ownerId)
            .collection('payments')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (_, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                widget.isEnglish ? 'Error loading data' : 'ڈیٹا لوڈ نہیں ہو سکا',
                style: widget.isEnglish ? null : _urdu,
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          final received =
              docs.where((d) => d['type'] == 'received').toList();
          final sent = docs.where((d) => d['type'] == 'sent').toList();

          final totalReceived = received.fold<num>(
              0, (s, d) => s + (d['amount'] ?? 0));
          final totalSent =
              sent.fold<num>(0, (s, d) => s + (d['amount'] ?? 0));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _slipCard(),
                const SizedBox(height: 16),

                Row(
                  children: [
                    _summaryCard(
                      widget.isEnglish ? 'Total Received' : 'کل موصول',
                      totalReceived,
                    ),
                    const SizedBox(width: 12),
                    _summaryCard(
                      widget.isEnglish ? 'Total Sent' : 'کل بھیجے گئے',
                      totalSent,
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                _sectionTitle(
                    widget.isEnglish ? 'Payments Received' : 'موصول شدہ ادائیگیاں'),
                if (received.isEmpty)
                  _emptyText(widget.isEnglish
                      ? 'No received payments'
                      : 'کوئی موصول شدہ ادائیگی نہیں'),
                ...received.map((d) => _paymentTile(d, true)),

                const SizedBox(height: 24),
                _sectionTitle(
                    widget.isEnglish ? 'Payments To Send' : 'بھیجنے والی ادائیگیاں'),
                if (sent.isEmpty)
                  _emptyText(widget.isEnglish
                      ? 'No pending payments'
                      : 'کوئی بقایا ادائیگی نہیں'),
                ...sent.map((d) => _paymentTile(d, false)),
              ],
            ),
          );
        },
      ),
    );
  }

  // =====================================================
  Widget _slipCard() {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SlipsContactsScreen(isEnglish: widget.isEnglish),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xff11998e), Color(0xff38ef7d)],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const Icon(Icons.receipt_long, color: Colors.white, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.isEnglish
                    ? 'Milk Buyers & WhatsApp Slips'
                    : 'دودھ خریدار اور واٹس ایپ سلپس',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white),
          ],
        ),
      ),
    );
  }

  // =====================================================
  Widget _summaryCard(String title, num value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient:
              const LinearGradient(colors: [Colors.indigo, Colors.deepPurple]),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(title,
                style: const TextStyle(color: Colors.white, fontSize: 14)),
            const SizedBox(height: 8),
            Text(
              'Rs ${value.toStringAsFixed(0)}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _emptyText(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(text,
          style: const TextStyle(color: Colors.grey)),
    );
  }

  // =====================================================
  Widget _paymentTile(QueryDocumentSnapshot doc, bool received) {
    final data = doc.data() as Map<String, dynamic>;
    final completed = data['completed'] == true;

    final Timestamp? ts = data['createdAt'];
    final date =
        ts == null ? '-' : ts.toDate().toString().substring(0, 10);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          received ? Icons.call_received : Icons.call_made,
          color: received ? Colors.green : Colors.red,
        ),
        title: Text(data['name'] ?? ''),
        subtitle: Text(
          (widget.isEnglish ? 'Date: ' : 'تاریخ: ') + date,
          style: widget.isEnglish ? null : _urdu,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Rs ${data['amount']}',
              style: TextStyle(
                color: received ? Colors.green : Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              icon: Icon(
                completed
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: completed ? Colors.green : Colors.grey,
              ),
              onPressed: () =>
                  doc.reference.update({'completed': !completed}),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => doc.reference.delete(),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  void _openAddPaymentSheet() {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String type = 'received';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.isEnglish ? 'Add Payment' : 'ادائیگی شامل کریں',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: widget.isEnglish ? 'Name' : 'نام',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: widget.isEnglish ? 'Amount' : 'رقم',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Text(widget.isEnglish ? 'Received' : 'موصول'),
                      selected: type == 'received',
                      onSelected: (_) =>
                          setModalState(() => type = 'received'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ChoiceChip(
                      label: Text(widget.isEnglish ? 'Sent' : 'بھیجا گیا'),
                      selected: type == 'sent',
                      onSelected: (_) =>
                          setModalState(() => type = 'sent'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.deepPurple,
                ),
                onPressed: () async {
                  await _firestore
                      .collection('users')
                      .doc(ownerId)
                      .collection('payments')
                      .add({
                    'name': nameCtrl.text.trim(),
                    'amount': int.parse(amountCtrl.text),
                    'type': type,
                    'completed': false,
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  Navigator.pop(context);
                },
                child: Text(
                  widget.isEnglish ? 'Save Payment' : 'محفوظ کریں',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
