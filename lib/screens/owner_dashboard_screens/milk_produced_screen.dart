import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class MilkProducedScreen extends StatefulWidget {
  final bool isEnglish;
  const MilkProducedScreen({super.key, required this.isEnglish});

  @override
  State<MilkProducedScreen> createState() => _MilkProducedScreenState();
}

class _MilkProducedScreenState extends State<MilkProducedScreen> {
  String selectedPeriod = 'Today';
  DateTimeRange? customRange;

  // -------- TOTAL MODE FORM ----------
  final _totalFormKey = GlobalKey<FormState>();
  final TextEditingController _morningController = TextEditingController();
  final TextEditingController _eveningController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  // -------- PER ANIMAL FORM ----------
  final _animalFormKey = GlobalKey<FormState>();
  final TextEditingController _animalMorningController = TextEditingController();
  final TextEditingController _animalEveningController = TextEditingController();
  DateTime _animalDate = DateTime.now();

  String? _selectedAnimalId;
  String? _selectedAnimalTag;
  String? _selectedAnimalType;

  // ====================== EDIT VARIABLES (YOUR EXISTING) ======================
  bool _isEditing = false;
  _MilkRecord? _editingRecord;

  @override
  void dispose() {
    _morningController.dispose();
    _eveningController.dispose();
    _animalMorningController.dispose();
    _animalEveningController.dispose();
    super.dispose();
  }

  // Helper to format date as yyyy-MM-dd for document ID
  String _dateId(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  // Firestore reference for current user – milk records collection
  CollectionReference<Map<String, dynamic>>? get _milkCollection {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('milk_records');
  }

  // Firestore reference for animals
  CollectionReference<Map<String, dynamic>>? get _animalsCollection {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('animals');
  }

  @override
  Widget build(BuildContext context) {
    final milkCollection = _milkCollection;

    if (milkCollection == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isEnglish ? 'Milk Records' : 'دودھ کا ریکارڈ'),
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black87),
        ),
        body: Center(
          child: Text(
            widget.isEnglish ? 'User not logged in' : 'یوزر لاگ ان نہیں ہے',
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEnglish ? 'Milk Records' : 'دودھ کا ریکارڈ'),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddMilkSheet(milkCollection),
        icon: const Icon(Icons.add),
        label: Text(widget.isEnglish ? 'Add Milk' : 'دودھ شامل کریں'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: milkCollection.orderBy('date', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                widget.isEnglish
                    ? 'Error loading data'
                    : 'ڈیٹا لوڈ کرنے میں مسئلہ',
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          // Convert to list of records with DateTime
          final allRecords = docs.map((doc) {
            final data = doc.data();
            final ts = data['date'] as Timestamp?;
            final date = ts?.toDate() ?? DateTime.now();
            final morning = (data['morning'] ?? 0).toDouble();
            final evening = (data['evening'] ?? 0).toDouble();
            final mode = (data['mode'] ?? 'total').toString();
            return _MilkRecord(
              id: doc.id,
              date: date,
              morning: morning,
              evening: evening,
              mode: mode,
            );
          }).toList();

          // Filter based on period / custom range
          final filtered = _filterByPeriod(allRecords);
          filtered.sort((a, b) => a.date.compareTo(b.date)); // for graph

          final totalMorning =
              filtered.fold<double>(0, (sum, r) => sum + r.morning);
          final totalEvening =
              filtered.fold<double>(0, (sum, r) => sum + r.evening);
          final total = totalMorning + totalEvening;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildPeriodSelector(),
                const SizedBox(height: 16),

                // TOTAL card (wide)
                _summaryBigCard(
                  title: widget.isEnglish
                      ? 'Total Milk Produced'
                      : 'کل تیار شدہ دودھ',
                  value: '${total.toStringAsFixed(1)} L',
                ),
                const SizedBox(height: 12),

                // Row: Morning & Evening
                Row(
                  children: [
                    Expanded(
                      child: _summarySmallCard(
                        widget.isEnglish ? 'Morning' : 'صبح',
                        '${totalMorning.toStringAsFixed(1)} L',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _summarySmallCard(
                        widget.isEnglish ? 'Evening' : 'شام',
                        '${totalEvening.toStringAsFixed(1)} L',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Graph title + Reset
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.isEnglish
                          ? 'Milk Graph (Morning vs Evening)'
                          : 'دودھ گراف (صبح بمقابلہ شام)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: () {
                        setState(() {
                          customRange = null;
                          selectedPeriod = 'Today';
                        });
                      },
                      tooltip: widget.isEnglish
                          ? 'Reset Filters'
                          : 'فلٹر ری سیٹ کریں',
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                filtered.isEmpty ? _noGraphData() : _milkBarGraph(filtered),

                const SizedBox(height: 24),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.isEnglish
                        ? 'Milk Records (List)'
                        : 'دودھ ریکارڈ (فہرست)',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                if (filtered.isEmpty)
                  Center(
                    child: Text(
                      widget.isEnglish
                          ? 'No records in this period'
                          : 'اس مدت میں کوئی ریکارڈ نہیں',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final rec = filtered[i];
                      return _recordTile(rec, milkCollection);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ====================== PERIOD / FILTER ======================

  Widget _buildPeriodSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        DropdownButton<String>(
          value: selectedPeriod,
          items: ['Today', 'Weekly', 'Monthly', 'Yearly']
              .map(
                (e) => DropdownMenuItem(
                  value: e,
                  child: Text(widget.isEnglish ? e : _translatePeriod(e)),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v == null) return;
            setState(() {
              selectedPeriod = v;
              customRange = null;
            });
          },
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
          onPressed: () async {
            final now = DateTime.now();
            final range = await showDateRangePicker(
              context: context,
              firstDate: DateTime(now.year - 2),
              lastDate: now,
            );
            if (range != null) {
              setState(() {
                customRange = range;
              });
            }
          },
          child: Text(widget.isEnglish ? 'Select Range' : 'رینج منتخب کریں'),
        ),
      ],
    );
  }

  List<_MilkRecord> _filterByPeriod(List<_MilkRecord> all) {
    if (all.isEmpty) return [];

    if (customRange != null) {
      final start = customRange!.start;
      final end = customRange!.end.add(const Duration(days: 1));
      return all
          .where((r) =>
              r.date.isAfter(start.subtract(const Duration(days: 1))) &&
              r.date.isBefore(end))
          .toList();
    }

    final now = DateTime.now();
    DateTime start;

    switch (selectedPeriod) {
      case 'Today':
        start = DateTime(now.year, now.month, now.day);
        break;
      case 'Weekly':
        start = now.subtract(const Duration(days: 7));
        break;
      case 'Monthly':
        start = DateTime(now.year, now.month - 1, now.day);
        break;
      case 'Yearly':
        start = DateTime(now.year - 1, now.month, now.day);
        break;
      default:
        start = DateTime(now.year, now.month, now.day);
    }

    return all
        .where((r) => r.date.isAfter(start) || _isSameDay(r.date, start))
        .toList();
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  // ====================== SUMMARY CARDS ======================

  Widget _summaryBigCard({required String title, required String value}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.blue, Colors.purple]),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summarySmallCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
  }

  // ====================== GRAPH ======================

  Widget _noGraphData() {
    return Container(
      height: 220,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        widget.isEnglish ? 'No graph data yet' : 'کوئی گراف ڈیٹا موجود نہیں',
        style: const TextStyle(color: Colors.grey),
      ),
    );
  }

  Widget _milkBarGraph(List<_MilkRecord> records) {
    final barGroups = <BarChartGroupData>[];
    for (int i = 0; i < records.length; i++) {
      final r = records[i];
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(toY: r.morning, color: Colors.blue, width: 7),
            BarChartRodData(toY: r.evening, color: Colors.purple, width: 7),
          ],
          barsSpace: 4,
        ),
      );
    }

    return Container(
      height: 260,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white,
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: BarChart(
        BarChartData(
          gridData: FlGridData(show: true),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 30),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= records.length) {
                    return const SizedBox.shrink();
                  }
                  final d = records[idx].date;
                  return Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      '${d.day}/${d.month}',
                      style: const TextStyle(fontSize: 10),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: barGroups,
        ),
      ),
    );
  }

  // ====================== NEW: DAY DETAILS SHEET (ONLY CHANGE YOU ASKED) ======================

  void _openDayDetailsSheet(
    CollectionReference<Map<String, dynamic>> milkCollection,
    _MilkRecord rec,
  ) {
    final docRef = milkCollection.doc(rec.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          maxChildSize: 0.92,
          minChildSize: 0.5,
          builder: (_, controller) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: docRef.snapshots(),
                builder: (context, docSnap) {
                  if (!docSnap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final data = docSnap.data!.data() ?? {};
                  final morning = (data['morning'] ?? 0).toDouble();
                  final evening = (data['evening'] ?? 0).toDouble();
                  final total = morning + evening;

                  final dateText =
                      '${rec.date.day}/${rec.date.month}/${rec.date.year}';

                  return SingleChildScrollView(
                    controller: controller,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // TOP SUMMARY (as you wanted)
                        Text(
                          widget.isEnglish ? 'Total' : 'کل',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.isEnglish ? 'Date: $dateText' : 'تاریخ: $dateText',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.isEnglish
                              ? 'Morning Total: ${morning.toStringAsFixed(1)} L'
                              : 'صبح کل: ${morning.toStringAsFixed(1)} L',
                        ),
                        Text(
                          widget.isEnglish
                              ? 'Evening Total: ${evening.toStringAsFixed(1)} L'
                              : 'شام کل: ${evening.toStringAsFixed(1)} L',
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.isEnglish
                              ? 'Total: ${total.toStringAsFixed(1)} L'
                              : 'کل: ${total.toStringAsFixed(1)} L',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),

                        const SizedBox(height: 14),
                        const Divider(),

                        // PER ANIMAL LIST (if exists)
                        Text(
                          widget.isEnglish ? 'Per Animal' : 'فی جانور',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),

                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: docRef.collection('animalEntries').snapshots(),
                          builder: (context, aSnap) {
                            if (aSnap.connectionState ==
                                ConnectionState.waiting) {
                              return const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: LinearProgressIndicator(),
                              );
                            }

                            final animalDocs = aSnap.data?.docs ?? [];
                            if (animalDocs.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  widget.isEnglish
                                      ? 'No animal entries for this day'
                                      : 'اس دن کے لیے کوئی فی جانور ریکارڈ نہیں',
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              );
                            }

                            return Column(
                              children: animalDocs.map((d) {
                                final a = d.data();
                                final tag = (a['tag'] ?? '').toString();
                                final type = (a['type'] ?? '').toString();
                                final am = (a['morning'] ?? 0).toDouble();
                                final ae = (a['evening'] ?? 0).toDouble();

                                return Card(
                                  margin: const EdgeInsets.symmetric(vertical: 6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: ListTile(
                                    title: Text('$tag ($type)'),
                                    subtitle: Text(
                                      widget.isEnglish
                                          ? 'Morning: ${am.toStringAsFixed(1)} L | Evening: ${ae.toStringAsFixed(1)} L'
                                          : 'صبح: ${am.toStringAsFixed(1)} L | شام: ${ae.toStringAsFixed(1)} L',
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit,
                                              color: Colors.orange),
                                          onPressed: () {
                                            _openAnimalEntryEditorSheet(
                                              milkCollection: milkCollection,
                                              dayDate: rec.date,
                                              dayDocId: rec.id,
                                              editingAnimalId: d.id,
                                              existing: a,
                                            );
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete,
                                              color: Colors.red),
                                          onPressed: () async {
                                            await d.reference.delete();
                                            await _recomputeAnimalTotals(
                                              docRef: docRef,
                                              dayDate: rec.date,
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),

                        const SizedBox(height: 12),

                        // ADD NEW ANIMAL DATA BUTTON (as you wanted)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.add),
                            label: Text(
                              widget.isEnglish
                                  ? 'Add New Animal Data'
                                  : 'نیا جانور ڈیٹا شامل کریں',
                            ),
                            onPressed: () {
                              _openAnimalEntryEditorSheet(
                                milkCollection: milkCollection,
                                dayDate: rec.date,
                                dayDocId: rec.id,
                                editingAnimalId: null,
                                existing: null,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _recomputeAnimalTotals({
    required DocumentReference<Map<String, dynamic>> docRef,
    required DateTime dayDate,
  }) async {
    final animalsSnap = await docRef.collection('animalEntries').get();
    double sumMorning = 0;
    double sumEvening = 0;

    for (final a in animalsSnap.docs) {
      final data = a.data();
      sumMorning += (data['morning'] ?? 0).toDouble();
      sumEvening += (data['evening'] ?? 0).toDouble();
    }

    final dayTotal = sumMorning + sumEvening;

    await docRef.set({
      'morning': sumMorning,
      'evening': sumEvening,
      'total': dayTotal,
      'date': Timestamp.fromDate(dayDate),
      'mode': 'animal',
    }, SetOptions(merge: true));
  }

  void _openAnimalEntryEditorSheet({
    required CollectionReference<Map<String, dynamic>> milkCollection,
    required DateTime dayDate,
    required String dayDocId,
    required String? editingAnimalId, // null => add
    required Map<String, dynamic>? existing,
  }) {
    final animalsCol = _animalsCollection;
    if (animalsCol == null) return;

    String? localAnimalId = editingAnimalId ?? (existing?['animalId']?.toString());
    String? localTag = existing?['tag']?.toString();
    String? localType = existing?['type']?.toString();

    final TextEditingController mCtrl = TextEditingController(
      text: existing != null ? (existing['morning'] ?? '').toString() : '',
    );
    final TextEditingController eCtrl = TextEditingController(
      text: existing != null ? (existing['evening'] ?? '').toString() : '',
    );

    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            padding: const EdgeInsets.all(18),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isEnglish
                        ? (editingAnimalId == null ? 'Add Animal Milk' : 'Edit Animal Milk')
                        : (editingAnimalId == null ? 'جانور دودھ شامل کریں' : 'جانور دودھ ترمیم کریں'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.isEnglish
                        ? 'Date locked: ${dayDate.day}/${dayDate.month}/${dayDate.year}'
                        : 'تاریخ لاک ہے: ${dayDate.day}/${dayDate.month}/${dayDate.year}',
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 12),

                  // Animal dropdown (disabled on edit to keep it simple + safe)
                  FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    future: animalsCol.orderBy('tag').get(),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.all(8.0),
                          child: LinearProgressIndicator(),
                        );
                      }
                      if (!snap.hasData || snap.data!.docs.isEmpty) {
                        return Text(
                          widget.isEnglish
                              ? 'No animals found (add animals first)'
                              : 'کوئی جانور نہیں ملا (پہلے جانور شامل کریں)',
                          style: const TextStyle(color: Colors.grey),
                        );
                      }

                      final allDocs = snap.data!.docs;
                      final filtered = allDocs.where((d) {
                        final status = (d['status'] ?? '').toString();
                        return status != 'Newborn' && status != 'Dead';
                      }).toList();

                      final items = filtered.map((doc) {
                        final tag = (doc['tag'] ?? '').toString();
                        final type = (doc['type'] ?? '').toString();
                        return DropdownMenuItem<String>(
                          value: doc.id,
                          child: Text('$tag ($type)'),
                        );
                      }).toList();

                      return DropdownButtonFormField<String>(
                        initialValue: localAnimalId,
                        items: items,
                        decoration: InputDecoration(
                          labelText: widget.isEnglish ? 'Select Animal' : 'جانور منتخب کریں',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onChanged: editingAnimalId != null
                            ? null
                            : (val) {
                                localAnimalId = val;
                                if (val != null) {
                                  final doc = filtered.firstWhere((d) => d.id == val);
                                  localTag = (doc['tag'] ?? '').toString();
                                  localType = (doc['type'] ?? '').toString();
                                } else {
                                  localTag = null;
                                  localType = null;
                                }
                              },
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return widget.isEnglish ? 'Select animal' : 'جانور منتخب کریں';
                          }
                          return null;
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    controller: mCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: widget.isEnglish ? 'Morning (L)' : 'صبح (لیٹر)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return widget.isEnglish ? 'Enter morning milk' : 'صبح کا دودھ درج کریں';
                      }
                      if (double.tryParse(v.trim()) == null) {
                        return widget.isEnglish ? 'Invalid number' : 'غلط نمبر';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    controller: eCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: widget.isEnglish ? 'Evening (L)' : 'شام (لیٹر)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return widget.isEnglish ? 'Enter evening milk' : 'شام کا دودھ درج کریں';
                      }
                      if (double.tryParse(v.trim()) == null) {
                        return widget.isEnglish ? 'Invalid number' : 'غلط نمبر';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        if (localAnimalId == null) return;

                        // If editing and tag/type missing in existing, still fetch from animals
                        if (localTag == null || localType == null) {
                          final animalDoc = await animalsCol.doc(localAnimalId).get();
                          final ad = animalDoc.data() ?? {};
                          localTag = (ad['tag'] ?? '').toString();
                          localType = (ad['type'] ?? '').toString();
                        }

                        final morning = double.parse(mCtrl.text.trim());
                        final evening = double.parse(eCtrl.text.trim());
                        final total = morning + evening;

                        final docRef = milkCollection.doc(dayDocId);

                        final subRef = docRef.collection('animalEntries').doc(localAnimalId);
                        await subRef.set({
                          'animalId': localAnimalId,
                          'tag': localTag,
                          'type': localType,
                          'morning': morning,
                          'evening': evening,
                          'total': total,
                        }, SetOptions(merge: true));

                        await _recomputeAnimalTotals(docRef: docRef, dayDate: dayDate);

                        if (mounted) Navigator.pop(context);
                      },
                      child: Text(widget.isEnglish ? 'Save' : 'محفوظ کریں'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ====================== LIST TILE (NOW ADDED ONTAP ONLY) ======================

  void _openEditMilkSheet(
    CollectionReference<Map<String, dynamic>> milkCollection,
    _MilkRecord rec,
  ) {
    _isEditing = true;
    _editingRecord = rec;

    _selectedDate = rec.date;
    _animalDate = rec.date;

    _morningController.text = rec.morning.toString();
    _eveningController.text = rec.evening.toString();

    _animalMorningController.text = rec.morning.toString();
    _animalEveningController.text = rec.evening.toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          minChildSize: 0.5,
          builder: (_, controller) {
            return DefaultTabController(
              length: 2,
              initialIndex: rec.mode == 'animal' ? 1 : 0,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    TabBar(
                      labelColor: Colors.blue,
                      tabs: const [
                        Tab(text: 'Total'),
                        Tab(text: 'Per Animal'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _buildTotalEntryTab(milkCollection, controller),
                          _buildPerAnimalEntryTab(milkCollection, controller),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ).whenComplete(() {
      _isEditing = false;
      _editingRecord = null;
    });
  }

  Widget _recordTile(
    _MilkRecord rec,
    CollectionReference<Map<String, dynamic>> collection,
  ) {
    final dateText = '${rec.date.day}/${rec.date.month}/${rec.date.year}';
    final modeText = rec.mode == 'animal'
        ? (widget.isEnglish ? 'Per Animal' : 'فی جانور')
        : (widget.isEnglish ? 'Total' : 'کل');

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: const Icon(Icons.local_drink, color: Colors.blue),
        title: Text(dateText),
        subtitle: Text(
          widget.isEnglish
              ? 'Morning: ${rec.morning} L | Evening: ${rec.evening} L ($modeText)'
              : 'صبح: ${rec.morning} L | شام: ${rec.evening} L ($modeText)',
        ),

        // ✅ ONLY ADDITION: TAP OPENS YOUR REQUESTED DETAILS VIEW
        onTap: () => _openDayDetailsSheet(collection, rec),

        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.orange),
              onPressed: () => _openEditMilkSheet(collection, rec),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _confirmDeleteDay(collection, rec),
            ),
          ],
        ),
      ),
    );
  }

  // ====================== ADD SHEET (TOTAL / PER-ANIMAL) ======================

  void _openAddMilkSheet(
    CollectionReference<Map<String, dynamic>> milkCollection,
  ) {
    // reset forms
    _selectedDate = DateTime.now();
    _morningController.clear();
    _eveningController.clear();
    _animalDate = DateTime.now();
    _animalMorningController.clear();
    _animalEveningController.clear();
    _selectedAnimalId = null;
    _selectedAnimalTag = null;
    _selectedAnimalType = null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: DraggableScrollableSheet(
            initialChildSize: 0.7,
            maxChildSize: 0.9,
            minChildSize: 0.5,
            builder: (_, controller) {
              return DefaultTabController(
                length: 2,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TabBar(
                        labelColor: Colors.blue,
                        unselectedLabelColor: Colors.grey,
                        indicatorColor: Colors.blue,
                        tabs: [
                          Tab(
                            text: widget.isEnglish ? 'Total (Day)' : 'کل (دن)',
                          ),
                          Tab(
                            text: widget.isEnglish ? 'Per Animal' : 'فی جانور',
                          ),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildTotalEntryTab(milkCollection, controller),
                            _buildPerAnimalEntryTab(milkCollection, controller),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  // ------- Tab 1: Total per day --------
  Widget _buildTotalEntryTab(
    CollectionReference<Map<String, dynamic>> milkCollection,
    ScrollController sheetController,
  ) {
    return SingleChildScrollView(
      controller: sheetController,
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _totalFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isEnglish
                  ? 'Add Total Milk for a Day'
                  : 'کسی دن کے لیے کل دودھ شامل کریں',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),

            // DATE PICKER
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  setState(() => _selectedDate = picked);
                }
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.isEnglish
                          ? 'Date: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'
                          : 'تاریخ: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                    ),
                    const Icon(Icons.calendar_today, size: 18),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // MORNING
            TextFormField(
              controller: _morningController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: widget.isEnglish ? 'Morning (L)' : 'صبح (لیٹر)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return widget.isEnglish
                      ? 'Enter morning milk'
                      : 'صبح کا دودھ درج کریں';
                }
                if (double.tryParse(v.trim()) == null) {
                  return widget.isEnglish ? 'Invalid number' : 'غلط نمبر';
                }
                return null;
              },
            ),

            const SizedBox(height: 12),

            // EVENING
            TextFormField(
              controller: _eveningController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: widget.isEnglish ? 'Evening (L)' : 'شام (لیٹر)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return widget.isEnglish
                      ? 'Enter evening milk'
                      : 'شام کا دودھ درج کریں';
                }
                if (double.tryParse(v.trim()) == null) {
                  return widget.isEnglish ? 'Invalid number' : 'غلط نمبر';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => _saveTotalRecord(milkCollection),
                child: Text(widget.isEnglish ? 'Save' : 'محفوظ کریں'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveTotalRecord(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    if (!_totalFormKey.currentState!.validate()) return;

    final morning = double.parse(_morningController.text.trim());
    final evening = double.parse(_eveningController.text.trim());
    final total = morning + evening;

    final docId = _isEditing ? _editingRecord!.id : _dateId(_selectedDate);

    await collection.doc(docId).set({
      'morning': morning,
      'evening': evening,
      'total': total,
      'date': Timestamp.fromDate(_selectedDate),
      'mode': 'total',
    }, SetOptions(merge: true));

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEnglish ? 'Milk record saved' : 'دودھ ریکارڈ محفوظ ہو گیا',
          ),
        ),
      );
    }
  }

  // ------- Tab 2: Per Animal --------

  Widget _buildPerAnimalEntryTab(
    CollectionReference<Map<String, dynamic>> milkCollection,
    ScrollController sheetController,
  ) {
    final animalsCol = _animalsCollection;

    return SingleChildScrollView(
      controller: sheetController,
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _animalFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isEnglish
                  ? 'Add Milk Per Animal'
                  : 'ہر جانور کے حساب سے دودھ شامل کریں',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),

            // DATE PICKER
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _animalDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  setState(() => _animalDate = picked);
                }
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.isEnglish
                          ? 'Date: ${_animalDate.day}/${_animalDate.month}/${_animalDate.year}'
                          : 'تاریخ: ${_animalDate.day}/${_animalDate.month}/${_animalDate.year}',
                    ),
                    const Icon(Icons.calendar_today, size: 18),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ANIMAL DROPDOWN
            if (animalsCol == null)
              Text(
                widget.isEnglish
                    ? 'No user found for animals'
                    : 'جانوروں کے لیے صارف نہیں ملا',
                style: const TextStyle(color: Colors.red),
              )
            else
              FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                future: animalsCol.orderBy('tag').get(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: LinearProgressIndicator(),
                    );
                  }
                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        widget.isEnglish
                            ? 'No animals found (add animals first)'
                            : 'کوئی جانور نہیں ملا (پہلے جانور شامل کریں)',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    );
                  }

                  // Filter: exclude Newborn & Dead
                  final allDocs = snap.data!.docs;
                  final filtered = allDocs.where((d) {
                    final status = (d['status'] ?? '').toString();
                    return status != 'Newborn' && status != 'Dead';
                  }).toList();

                  if (filtered.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        widget.isEnglish
                            ? 'No eligible animals (excluding newborn & dead)'
                            : 'کوئی موزوں جانور نہیں (نوزائیدہ اور مردہ شامل نہیں)',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    );
                  }

                  // Build dropdown items
                  final items = filtered.map((doc) {
                    final tag = (doc['tag'] ?? '').toString();
                    final type = (doc['type'] ?? '').toString();
                    return DropdownMenuItem<String>(
                      value: doc.id,
                      child: Text('$tag ($type)'),
                    );
                  }).toList();

                  return DropdownButtonFormField<String>(
                    initialValue: _selectedAnimalId,
                    items: items,
                    decoration: InputDecoration(
                      labelText:
                          widget.isEnglish ? 'Select Animal' : 'جانور منتخب کریں',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onChanged: (val) {
                      setState(() {
                        _selectedAnimalId = val;
                        if (val != null) {
                          final doc = filtered.firstWhere((d) => d.id == val);
                          _selectedAnimalTag = (doc['tag'] ?? '').toString();
                          _selectedAnimalType = (doc['type'] ?? '').toString();
                        } else {
                          _selectedAnimalTag = null;
                          _selectedAnimalType = null;
                        }
                      });
                    },
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return widget.isEnglish
                            ? 'Select animal'
                            : 'جانور منتخب کریں';
                      }
                      return null;
                    },
                  );
                },
              ),

            const SizedBox(height: 12),

            // MORNING
            TextFormField(
              controller: _animalMorningController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: widget.isEnglish ? 'Morning (L)' : 'صبح (لیٹر)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return widget.isEnglish
                      ? 'Enter morning milk'
                      : 'صبح کا دودھ درج کریں';
                }
                if (double.tryParse(v.trim()) == null) {
                  return widget.isEnglish ? 'Invalid number' : 'غلط نمبر';
                }
                return null;
              },
            ),

            const SizedBox(height: 12),

            // EVENING
            TextFormField(
              controller: _animalEveningController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: widget.isEnglish ? 'Evening (L)' : 'شام (لیٹر)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return widget.isEnglish
                      ? 'Enter evening milk'
                      : 'شام کا دودھ درج کریں';
                }
                if (double.tryParse(v.trim()) == null) {
                  return widget.isEnglish ? 'Invalid number' : 'غلط نمبر';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => _savePerAnimalRecord(milkCollection),
                child: Text(widget.isEnglish ? 'Save' : 'محفوظ کریں'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _savePerAnimalRecord(
    CollectionReference<Map<String, dynamic>> milkCollection,
  ) async {
    if (!_animalFormKey.currentState!.validate()) return;
    if (_selectedAnimalId == null ||
        _selectedAnimalTag == null ||
        _selectedAnimalType == null) {
      return;
    }

    final morning = double.parse(_animalMorningController.text.trim());
    final evening = double.parse(_animalEveningController.text.trim());
    final total = morning + evening;

    final dateId = _isEditing ? _editingRecord!.id : _dateId(_animalDate);

    final docRef = milkCollection.doc(dateId);

    // 1) Save / update animal entry in subcollection
    final subRef = docRef.collection('animalEntries').doc(_selectedAnimalId);
    await subRef.set({
      'animalId': _selectedAnimalId,
      'tag': _selectedAnimalTag,
      'type': _selectedAnimalType,
      'morning': morning,
      'evening': evening,
      'total': total,
    }, SetOptions(merge: true));

    // 2) Recompute totals from all animalEntries for that date
    final animalsSnap = await docRef.collection('animalEntries').get();
    double sumMorning = 0;
    double sumEvening = 0;

    for (final a in animalsSnap.docs) {
      final data = a.data();
      sumMorning += (data['morning'] ?? 0).toDouble();
      sumEvening += (data['evening'] ?? 0).toDouble();
    }

    final dayTotal = sumMorning + sumEvening;

    // 3) Write main doc with aggregated totals & mode = 'animal'
    await docRef.set({
      'morning': sumMorning,
      'evening': sumEvening,
      'total': dayTotal,
      'date': Timestamp.fromDate(_animalDate),
      'mode': 'animal',
    }, SetOptions(merge: true));

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEnglish
                ? 'Per-animal milk saved'
                : 'فی جانور دودھ محفوظ ہوگیا',
          ),
        ),
      );
    }
  }

  // ====================== DELETE DAY (doc + subcollection) ======================

  void _confirmDeleteDay(
    CollectionReference<Map<String, dynamic>> collection,
    _MilkRecord rec,
  ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(widget.isEnglish ? 'Delete Record' : 'ریکارڈ حذف کریں'),
        content: Text(
          widget.isEnglish
              ? 'Delete milk record for ${rec.date.day}/${rec.date.month}/${rec.date.year}? This will also remove per-animal entries for that day.'
              : 'کیا آپ ${rec.date.day}/${rec.date.month}/${rec.date.year} کا دودھ ریکارڈ حذف کرنا چاہتے ہیں؟ اس دن کے فی جانور ریکارڈ بھی حذف ہو جائیں گے۔',
        ),
        actions: [
          TextButton(
            child: Text(widget.isEnglish ? 'Cancel' : 'منسوخ'),
            onPressed: () => Navigator.pop(context),
          ),
          TextButton(
            child: Text(
              widget.isEnglish ? 'Delete' : 'حذف کریں',
              style: const TextStyle(color: Colors.red),
            ),
            onPressed: () async {
              Navigator.pop(context);
              final docRef = collection.doc(rec.id);

              // delete subcollection animalEntries
              final animalsSnap = await docRef.collection('animalEntries').get();
              for (final a in animalsSnap.docs) {
                await a.reference.delete();
              }

              await docRef.delete();
            },
          ),
        ],
      ),
    );
  }

  // ====================== TRANSLATION HELPERS ======================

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

// Simple model for internal use
class _MilkRecord {
  final String id;
  final DateTime date;
  final double morning;
  final double evening;
  final String mode;

  _MilkRecord({
    required this.id,
    required this.date,
    required this.morning,
    required this.evening,
    required this.mode,
  });

  double get total => morning + evening;
}
