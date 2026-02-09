import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'expense_category_screen.dart';

class ExpensesScreen extends StatefulWidget {
  final bool isEnglish;
  const ExpensesScreen({super.key, required this.isEnglish});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  String selectedPeriod = 'Today';
  DateTimeRange? customRange;

  String get _ownerId => _auth.currentUser!.uid;

  TextStyle get _urdu => const TextStyle(fontFamily: 'NotoNastaliq');

  final List<Map<String, dynamic>> categories = [
    {
      'key': 'feed',
      'en': 'Feed',
      'ur': 'چار',
      'icon': Icons.grass,
      'color': Colors.green,
    },
    {
      'key': 'medicine',
      'en': 'Medicine',
      'ur': 'ادویات',
      'icon': Icons.medical_services,
      'color': Colors.red,
    },
    {
      'key': 'animal',
      'en': 'Animal Purchase',
      'ur': 'جانور کی خرید',
      'icon': Icons.pets,
      'color': Colors.orange,
    },
    {
      'key': 'maintenance',
      'en': 'Maintenance',
      'ur': 'مرمت',
      'icon': Icons.build,
      'color': Colors.blueGrey,
    },
    {
      'key': 'employees',
      'en': 'Employees',
      'ur': 'ملازمین',
      'icon': Icons.people,
      'color': Colors.blue,
    },
    {
      'key': 'other',
      'en': 'Other Expenses',
      'ur': 'دیگر اخراجات',
      'icon': Icons.more_horiz,
      'color': Colors.purple,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEnglish ? 'Expenses' : 'اخراجات',
          style: widget.isEnglish ? null : _urdu,
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _periodSelector(),
            const SizedBox(height: 16),
            _totalExpensesCard(),
            const SizedBox(height: 24),
            Expanded(child: _categoriesList()),
          ],
        ),
      ),
    );
  }

  // ================= PERIOD =================
  Widget _periodSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        DropdownButton<String>(
          value: selectedPeriod,
          items: ['Today', 'Weekly', 'Monthly', 'Yearly']
              .map(
                (e) => DropdownMenuItem(
                  value: e,
                  child: Text(
                    widget.isEnglish ? e : _translatePeriod(e),
                    style: widget.isEnglish ? null : _urdu,
                  ),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => selectedPeriod = v!),
        ),
        ElevatedButton(
          onPressed: () async {
            final range = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (range != null) setState(() => customRange = range);
          },
          child: Text(widget.isEnglish ? 'Select Range' : 'رینج منتخب کریں'),
        ),
      ],
    );
  }

  // ================= TOTAL =================
  Widget _totalExpensesCard() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('users')
          .doc(_ownerId)
          .collection('expenses')
          .snapshots(),
      builder: (_, snap) {
        if (!snap.hasData) return const SizedBox();

        double total = 0;
        for (var d in snap.data!.docs) {
          total += (d['amount'] ?? 0).toDouble();
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Colors.blue, Colors.purple],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Text(
                widget.isEnglish ? 'Total Expenses' : 'کل اخراجات',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Rs ${total.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ================= CATEGORIES =================
  Widget _categoriesList() {
    return ListView.builder(
      itemCount: categories.length,
      itemBuilder: (_, i) {
        final c = categories[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _openCategory(c),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: (c['color'] as Color).withOpacity(.15),
                    child: Icon(
                      c['icon'] as IconData,
                      color: c['color'] as Color,
                      size: 28,
                    ),
                  ),

                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      widget.isEnglish ? c['en'] : c['ur'],
                      style: widget.isEnglish
                          ? const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            )
                          : _urdu,
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 18),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openCategory(Map<String, dynamic> category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseCategoryScreen(
          isEnglish: widget.isEnglish,
          ownerId: _ownerId,
          category: category,
        ),
      ),
    );
  }

  String _translatePeriod(String p) {
    switch (p) {
      case 'Today':
        return 'آج';
      case 'Weekly':
        return 'ہفتہ وار';
      case 'Monthly':
        return 'ماہانہ';
      case 'Yearly':
        return 'سالانہ';
      default:
        return p;
    }
  }
}
