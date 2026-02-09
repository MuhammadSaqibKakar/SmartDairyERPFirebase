import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AnalyticsScreen extends StatefulWidget {
  final bool isEnglish;
  const AnalyticsScreen({super.key, required this.isEnglish});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get ownerId => _auth.currentUser!.uid;

  TextStyle get _urdu => const TextStyle(fontFamily: 'NotoNastaliq');
  TextStyle? get _t => widget.isEnglish ? null : _urdu;

  // ----------------------------
  // Helpers (ROBUST parsing)
  // ----------------------------
  DateTime? _readAnyDate(Map<String, dynamic> data) {
    final v = data['date'] ?? data['createdAt'] ?? data['timestamp'];
    if (v == null) return null;

    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;

    // Sometimes people store ISO string
    if (v is String) {
      try {
        return DateTime.parse(v);
      } catch (_) {
        return null;
      }
    }

    return null;
  }

  double _readAnyNumber(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0;
    return 0;
  }

  double _readMilkValue(Map<String, dynamic> data) {
    // Try common keys for milk litres
    const keys = [
      'milk',
      'litres',
      'liters',
      'quantity',
      'qty',
      'total',
      'totalMilk',
      'milkLitres',
      'milk_litres',
    ];
    for (final k in keys) {
      if (data.containsKey(k)) return _readAnyNumber(data[k]);
    }
    return 0;
  }

  double _readExpenseValue(Map<String, dynamic> data) {
    // Try common keys for expenses amount
    const keys = [
      'amount',
      'cost',
      'price',
      'total',
      'value',
    ];
    for (final k in keys) {
      if (data.containsKey(k)) return _readAnyNumber(data[k]);
    }
    return 0;
  }

  // ----------------------------
  // Aggregations
  // ----------------------------
  List<FlSpot> _milkLast7DaysSpots(List<QueryDocumentSnapshot> docs) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));

    // Group by yyyy-MM-dd
    final Map<String, double> daily = {};

    for (final d in docs) {
      final data = (d.data() as Map<String, dynamic>);
      final dt = _readAnyDate(data);
      if (dt == null) continue;

      final day = DateTime(dt.year, dt.month, dt.day);
      if (day.isBefore(start)) continue;

      final key = DateFormat('yyyy-MM-dd').format(day);
      daily[key] = (daily[key] ?? 0) + _readMilkValue(data);
    }

    // Build exactly 7 points (x = 0..6)
    final List<FlSpot> spots = [];
    for (int i = 0; i < 7; i++) {
      final day = start.add(Duration(days: i));
      final key = DateFormat('yyyy-MM-dd').format(day);
      spots.add(FlSpot(i.toDouble(), (daily[key] ?? 0)));
    }
    return spots;
  }

  List<FlSpot> _expensesThisMonthSpots(List<QueryDocumentSnapshot> docs) {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);

    final Map<int, double> daily = {}; // day -> total

    for (final d in docs) {
      final data = (d.data() as Map<String, dynamic>);
      final dt = _readAnyDate(data);
      if (dt == null) continue;

      final dayOnly = DateTime(dt.year, dt.month, dt.day);
      if (dayOnly.isBefore(monthStart)) continue;

      final amt = _readExpenseValue(data);
      daily[dt.day] = (daily[dt.day] ?? 0) + amt;
    }

    final keys = daily.keys.toList()..sort();
    return keys.map((day) => FlSpot(day.toDouble(), daily[day] ?? 0)).toList();
  }

  // ----------------------------
  @override
  Widget build(BuildContext context) {
    final animalsStream = _firestore
        .collection('users')
        .doc(ownerId)
        .collection('animals')
        .snapshots();

    // NOTE: We do NOT use where/orderBy to avoid index issues.
    // We filter in-app by date. This also fixes “loading forever” on missing index.
    final milkStream = _firestore
        .collection('users')
        .doc(ownerId)
        .collection('milk_records')
        .snapshots();

    final expensesStream = _firestore
        .collection('users')
        .doc(ownerId)
        .collection('expenses')
        .snapshots();

    final inventoryLowStream = _firestore
        .collection('users')
        .doc(ownerId)
        .collection('inventory')
        .where('quantity', isLessThanOrEqualTo: 5)
        .snapshots();

    final workersStream = _firestore
        .collection("users")
        .where("ownerId", isEqualTo: ownerId)
        .where("role", isEqualTo: "Worker")
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEnglish ? "Analytics" : "تجزیات", style: _t),
        elevation: 1,
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // =============================
          // ANIMAL SUMMARY
          // =============================
          StreamBuilder<QuerySnapshot>(
            stream: animalsStream,
            builder: (_, snap) {
              if (snap.hasError) {
                return Text(widget.isEnglish ? "Error loading animals" : "جانور لوڈ نہیں ہو رہے", style: _t);
              }
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());

              int healthy = 0, sick = 0, dead = 0;
              for (var d in snap.data!.docs) {
                final status = (d['status'] ?? 'Healthy').toString();
                if (status == 'Healthy') healthy++;
                if (status == 'Sick') sick++;
                if (status == 'Dead') dead++;
              }

              return Row(
                children: [
                  Expanded(child: _summaryCard(widget.isEnglish ? "Healthy" : "صحت مند", healthy, Colors.green)),
                  const SizedBox(width: 12),
                  Expanded(child: _summaryCard(widget.isEnglish ? "Sick" : "بیمار", sick, Colors.orange)),
                  const SizedBox(width: 12),
                  Expanded(child: _summaryCard(widget.isEnglish ? "Dead" : "ہلاک", dead, Colors.red)),
                ],
              );
            },
          ),

          const SizedBox(height: 30),

          // =============================
          // MILK CHART (LIVE)
          // =============================
          _sectionTitle(widget.isEnglish ? "Milk Production (Last 7 Days)" : "دودھ کی پیداوار (آخری 7 دن)"),
          StreamBuilder<QuerySnapshot>(
            stream: milkStream,
            builder: (_, snap) {
              if (snap.hasError) {
                return _emptyChartBox(widget.isEnglish ? "Error loading milk data" : "دودھ کا ڈیٹا لوڈ نہیں ہو رہا");
              }
              if (!snap.hasData) return _loadingChartBox();

              final spots = _milkLast7DaysSpots(snap.data!.docs);

              // If all 0, show “No data”
              final allZero = spots.every((s) => s.y == 0);
              if (allZero) {
                return _emptyChartBox(widget.isEnglish ? "No milk data in last 7 days" : "آخری 7 دن کا دودھ ڈیٹا موجود نہیں");
              }

              return _chartContainer(
                data: spots,
                color: Colors.blue,
                xTitleBuilder: (x) {
                  // x = 0..6 => show day labels
                  final now = DateTime.now();
                  final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
                  final day = start.add(Duration(days: x.toInt()));
                  return DateFormat('E').format(day); // Mon/Tue...
                },
                minX: 0,
                maxX: 6,
              );
            },
          ),

          const SizedBox(height: 30),

          // =============================
          // EXPENSE CHART (LIVE)
          // =============================
          _sectionTitle(widget.isEnglish ? "Expenses (This Month)" : "اخراجات (اس ماہ)"),
          StreamBuilder<QuerySnapshot>(
            stream: expensesStream,
            builder: (_, snap) {
              if (snap.hasError) {
                return _emptyChartBox(widget.isEnglish ? "Error loading expenses" : "اخراجات لوڈ نہیں ہو رہے");
              }
              if (!snap.hasData) return _loadingChartBox();

              final spots = _expensesThisMonthSpots(snap.data!.docs);
              if (spots.isEmpty) {
                return _emptyChartBox(widget.isEnglish ? "No expenses this month" : "اس ماہ کوئی اخراجات نہیں");
              }

              final maxX = spots.map((e) => e.x).fold<double>(1, (p, c) => c > p ? c : p);
              return _chartContainer(
                data: spots,
                color: Colors.red,
                xTitleBuilder: (x) => x.toInt().toString(),
                minX: 1,
                maxX: maxX,
              );
            },
          ),

          const SizedBox(height: 30),

          // =============================
          // INVENTORY ALERTS
          // =============================
          _sectionTitle(widget.isEnglish ? "Inventory Alerts" : "اسٹاک الرٹس"),
          StreamBuilder<QuerySnapshot>(
            stream: inventoryLowStream,
            builder: (_, snap) {
              if (snap.hasError) {
                return Text(widget.isEnglish ? "Error loading inventory" : "اسٹاک لوڈ نہیں ہو رہا", style: _t);
              }
              if (!snap.hasData) return const SizedBox();

              final items = snap.data!.docs;
              if (items.isEmpty) {
                return Text(
                  widget.isEnglish ? "All items are sufficiently stocked." : "تمام اشیاء مناسب مقدار میں موجود ہیں۔",
                  style: const TextStyle(color: Colors.grey),
                );
              }

              return Column(
                children: items.map((d) {
                  final data = d.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? data['itemName'] ?? '').toString();
                  final qty = (data['quantity'] ?? 0).toString();
                  final unit = (data['unit'] ?? '').toString();

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.warning, color: Colors.red),
                    title: Text(name, style: _t),
                    subtitle: Text("$qty $unit", style: const TextStyle(color: Colors.grey)),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 30),

          // =============================
          // EMPLOYEES
          // =============================
          _sectionTitle(widget.isEnglish ? "Employee Overview" : "ملازمین کا خلاصہ"),
          StreamBuilder<QuerySnapshot>(
            stream: workersStream,
            builder: (_, snap) {
              if (snap.hasError) {
                return Text(widget.isEnglish ? "Error loading employees" : "ملازمین لوڈ نہیں ہو رہے", style: _t);
              }
              final count = snap.data?.docs.length ?? 0;
              return _employeeCard(count);
            },
          ),
        ]),
      ),
    );
  }

  // =============================
  // UI helpers
  // =============================
  Widget _summaryCard(String title, int value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value.toString(),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(title, style: _t),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: widget.isEnglish
            ? const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
            : _urdu.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _loadingChartBox() {
    return Container(
      height: 220,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: const CircularProgressIndicator(),
    );
  }

  Widget _emptyChartBox(String msg) {
    return Container(
      height: 220,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: Text(msg, style: _t ?? const TextStyle(color: Colors.grey)),
    );
  }

  Widget _chartContainer({
    required List<FlSpot> data,
    required Color color,
    required String Function(double x) xTitleBuilder,
    required double minX,
    required double maxX,
  }) {
    // Calculate maxY for better scaling
    final maxY = data.map((e) => e.y).fold<double>(0, (p, c) => c > p ? c : p);
    final safeMaxY = maxY <= 0 ? 10.0 : (maxY * 1.2);

    return Container(
      height: 220,
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: LineChart(
        LineChartData(
          minX: minX,
          maxX: maxX,
          minY: 0,
          maxY: safeMaxY,
          gridData: FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: (maxX - minX) >= 10 ? 5 : 1,
                getTitlesWidget: (value, meta) {
                  final txt = xTitleBuilder(value);
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(txt, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: data,
              isCurved: true,
              barWidth: 3,
              color: color,
              dotData: FlDotData(show: data.length <= 12),
              belowBarData: BarAreaData(show: true, color: color.withOpacity(0.10)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _employeeCard(int total) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.group, color: Colors.blue),
          const SizedBox(width: 10),
          Text(
            widget.isEnglish ? "Total Employees: $total" : "کل ملازمین: $total",
            style: widget.isEnglish ? const TextStyle(fontSize: 16) : _urdu.copyWith(fontSize: 16),
          ),
        ],
      ),
    );
  }
}
