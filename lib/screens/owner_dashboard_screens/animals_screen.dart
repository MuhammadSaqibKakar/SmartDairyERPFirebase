import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

class AnimalsScreen extends StatefulWidget {
  final bool isEnglish;
  const AnimalsScreen({super.key, required this.isEnglish});

  @override
  State<AnimalsScreen> createState() => _AnimalsScreenState();
}

class _AnimalsScreenState extends State<AnimalsScreen> {
  String selectedPeriod = 'Today';
  DateTimeRange? customRange;

  // ---------- FORM CONTROLLERS ----------
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _tagController = TextEditingController();
  final TextEditingController _breedController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();

  String _selectedType = "Cow";
  String _selectedStatus = "Healthy";
  bool _vaccinated = true;
  DocumentSnapshot<Map<String, dynamic>>? _editingDoc;

  @override
  void initState() {
    super.initState();
    _maybeSeedDemoData(); // 🔹 DEMO DATA (REMOVE THIS CALL LATER WHEN NOT NEEDED)
  }

  @override
  void dispose() {
    _tagController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  // =========================================================
  //  FIRESTORE HELPERS
  // =========================================================

  CollectionReference<Map<String, dynamic>>? _animalsCollection() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('animals');
  }

  // 🔹 DEMO SEEDING – will run once when collection is empty
  //    You can safely DELETE this whole method + its call in initState()
  //    when you start using real data.
  Future<void> _maybeSeedDemoData() async {
    final col = _animalsCollection();
    if (col == null) return;

    final snap = await col.limit(1).get();
    if (snap.docs.isNotEmpty) return; // already has data

    final demoAnimals = [
      {
        "tag": "Cow #1",
        "type": "Cow",
        "breed": "Sahiwal",
        "ageMonths": 36,
        "status": "Healthy",
        "vaccinated": true,
      },
      {
        "tag": "Cow #2",
        "type": "Cow",
        "breed": "Red Sindhi",
        "ageMonths": 20,
        "status": "Sick",
        "vaccinated": true,
      },
      {
        "tag": "Cow #3",
        "type": "Cow",
        "breed": "Cholistani",
        "ageMonths": 4,
        "status": "Newborn",
        "vaccinated": false,
      },
      {
        "tag": "Buffalo #1",
        "type": "Buffalo",
        "breed": "Nili-Ravi",
        "ageMonths": 40,
        "status": "Healthy",
        "vaccinated": true,
      },
      {
        "tag": "Buffalo #2",
        "type": "Buffalo",
        "breed": "Kundi",
        "ageMonths": 10,
        "status": "Sick",
        "vaccinated": false,
      },
      {
        "tag": "Cow #4",
        "type": "Cow",
        "breed": "Dhani",
        "ageMonths": 60,
        "status": "Dead",
        "vaccinated": true,
      },
      {
        "tag": "Buffalo #3",
        "type": "Buffalo",
        "breed": "Nili-Ravi",
        "ageMonths": 3,
        "status": "Newborn",
        "vaccinated": false,
      },
      {
        "tag": "Other #1",
        "type": "Other",
        "breed": "Goat - Local",
        "ageMonths": 12,
        "status": "Healthy",
        "vaccinated": true,
      },
      {
        "tag": "Other #2",
        "type": "Other",
        "breed": "Sheep - Balkhi",
        "ageMonths": 8,
        "status": "Sick",
        "vaccinated": false,
      },
      {
        "tag": "Cow #5",
        "type": "Cow",
        "breed": "Sahiwal",
        "ageMonths": 18,
        "status": "Healthy",
        "vaccinated": true,
      },
    ];

    for (final a in demoAnimals) {
      await col.add({
        ...a,
        "createdAt": FieldValue.serverTimestamp(),
        "isDemo": true, // just a tag – optional
      });
    }
  }

  // =========================================================
  //  UI BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final col = _animalsCollection();
    if (col == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isEnglish ? "Animals" : "جانور"),
        ),
        body: Center(
          child: Text(
            widget.isEnglish
                ? "No logged-in user. Please login again."
                : "کوئی صارف لاگ ان نہیں، براہ کرم دوبارہ لاگ ان کریں۔",
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEnglish ? "Animals" : "جانور"),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),

      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(widget.isEnglish ? "Add Animal" : "جانور شامل کریں"),
        onPressed: () => _openAnimalSheet(), // add new
      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: col.orderBy('createdAt', descending: false).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          final total = docs.length;
          final healthyCount =
              docs.where((d) => (d['status'] ?? '') == 'Healthy').length;
          final sickCount =
              docs.where((d) => (d['status'] ?? '') == 'Sick').length;
          final newbornCount =
              docs.where((d) => (d['status'] ?? '') == 'Newborn').length;
          final deadCount =
              docs.where((d) => (d['status'] ?? '') == 'Dead').length;
          final vaccinatedCount =
              docs.where((d) => (d['vaccinated'] ?? false) == true).length;

          final cows =
              docs.where((d) => (d['type'] ?? 'Cow') == 'Cow').toList();
          final buffaloes =
              docs.where((d) => (d['type'] ?? 'Cow') == 'Buffalo').toList();
          final others =
              docs.where((d) => (d['type'] ?? 'Cow') == 'Other').toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // PERIOD SELECTOR
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    DropdownButton<String>(
                      value: selectedPeriod,
                      items: ["Today", "Weekly", "Monthly", "Yearly"]
                          .map(
                            (e) => DropdownMenuItem(
                              value: e,
                              child: Text(widget.isEnglish
                                  ? e
                                  : translatePeriod(e)),
                            ),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setState(() => selectedPeriod = v ?? 'Today'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue),
                      onPressed: () async {
                        final range = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (range != null) {
                          setState(() => customRange = range);
                        }
                      },
                      child: Text(widget.isEnglish
                          ? "Select Range"
                          : "رینج منتخب کریں"),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // SUMMARY CARDS – ROW 1
                Row(
                  children: [
                    Expanded(
                      child: summaryCard(
                        widget.isEnglish ? "Total Animals" : "کل جانور",
                        "$total",
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: summaryCard(
                        widget.isEnglish ? "Newborn" : "نوزائیدہ",
                        "$newbornCount",
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // SUMMARY CARDS – ROW 2
                Row(
                  children: [
                    Expanded(
                      child: summaryCard(
                        widget.isEnglish ? "Healthy" : "صحت مند",
                        "$healthyCount",
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: summaryCard(
                        widget.isEnglish ? "Vaccinated" : "ویکسین شدہ",
                        "$vaccinatedCount",
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // SUMMARY CARDS – ROW 1
                Row(
                  children: [
                    Expanded(
                      child: summaryCard(
                        widget.isEnglish ? "Dead " : "مردہ",
                        "$deadCount",
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // BAR GRAPH: Health status
                total == 0
                    ? _noGraphData()
                    : _healthStatusBarGraph(
                        healthyCount, sickCount, newbornCount, deadCount),

                const SizedBox(height: 24),

                // LISTS BY CATEGORY
                if (cows.isNotEmpty) ...[
                  _sectionTitle(widget.isEnglish ? "Cows" : "گائے"),
                  const SizedBox(height: 8),
                  _animalList(cows),
                  const SizedBox(height: 16),
                ],

                if (buffaloes.isNotEmpty) ...[
                  _sectionTitle(widget.isEnglish ? "Buffaloes" : "بھینسیں"),
                  const SizedBox(height: 8),
                  _animalList(buffaloes),
                  const SizedBox(height: 16),
                ],

                if (others.isNotEmpty) ...[
                  _sectionTitle(widget.isEnglish ? "Other Animals" : "دیگر جانور"),
                  const SizedBox(height: 8),
                  _animalList(others),
                  const SizedBox(height: 16),
                ],

                if (total == 0)
                  Center(
                    child: Text(
                      widget.isEnglish
                          ? "No animals added yet"
                          : "ابھی کوئی جانور شامل نہیں کیا گیا",
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // =========================================================
  //  SUMMARY CARD
  // =========================================================

  Widget summaryCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.blue, Colors.purple]),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  //  HEALTH STATUS BAR GRAPH (OPTION C)
  // =========================================================

  Widget _noGraphData() {
    return Container(
      height: 200,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        widget.isEnglish ? "No graph data yet" : "کوئی گراف ڈیٹا نہیں",
        style: const TextStyle(color: Colors.grey),
      ),
    );
  }

  Widget _healthStatusBarGraph(
      int healthy, int sick, int newborn, int dead) {
    final maxVal =
        [healthy, sick, newborn, dead].fold<int>(0, (m, e) => e > m ? e : m);
    final double maxY = (maxVal == 0 ? 1 : maxVal).toDouble();

    return Container(
      height: 260,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3))
        ],
      ),
      child: BarChart(
        BarChartData(
          maxY: maxY + 1,
          gridData: FlGridData(show: true),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 30),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  String text;
                  switch (value.toInt()) {
                    case 0:
                      text = widget.isEnglish ? "Healthy" : "صحت مند";
                      break;
                    case 1:
                      text = widget.isEnglish ? "Sick" : "بیمار";
                      break;
                    case 2:
                      text = widget.isEnglish ? "Newborn" : "نوزائیدہ";
                      break;
                    case 3:
                      text = widget.isEnglish ? "Dead" : "مردہ";
                      break;
                    default:
                      text = '';
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      text,
                      style: const TextStyle(fontSize: 11),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            BarChartGroupData(
              x: 0,
              barRods: [BarChartRodData(toY: healthy.toDouble(), width: 16)],
            ),
            BarChartGroupData(
              x: 1,
              barRods: [BarChartRodData(toY: sick.toDouble(), width: 16)],
            ),
            BarChartGroupData(
              x: 2,
              barRods: [BarChartRodData(toY: newborn.toDouble(), width: 16)],
            ),
            BarChartGroupData(
              x: 3,
              barRods: [BarChartRodData(toY: dead.toDouble(), width: 16)],
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  //  LISTS & TILES
  // =========================================================

  Widget _sectionTitle(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _animalList(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: docs.length,
      itemBuilder: (_, i) => _animalTile(docs[i]),
    );
  }

  Widget _animalTile(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final String tag = data['tag'] ?? '';
    final String type = data['type'] ?? 'Cow';
    final String breed = data['breed'] ?? '';
    final String status = data['status'] ?? 'Healthy';
    final bool vaccinated = data['vaccinated'] ?? false;

    final bool isSick = status == "Sick";
    final bool isDead = status == "Dead";

    Color avatarColor;
    if (isDead) {
      avatarColor = Colors.grey;
    } else if (isSick) {
      avatarColor = Colors.red;
    } else {
      avatarColor = Colors.green;
    }

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: avatarColor,
          child: const Icon(Icons.pets, color: Colors.white),
        ),
        title: Text(tag),
        subtitle: Text("$breed • $type • $status"),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              vaccinated ? Icons.verified : Icons.close,
              color: vaccinated ? Colors.green : Colors.red,
              size: 18,
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.edit, size: 20),
              onPressed: () => _openAnimalSheet(doc: doc),
            ),
            IconButton(
              icon: const Icon(Icons.delete, size: 20, color: Colors.red),
              onPressed: () => _confirmDelete(doc),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
            widget.isEnglish ? "Delete Animal" : "جانور حذف کریں"),
        content: Text(widget.isEnglish
            ? "Are you sure you want to delete this animal?"
            : "کیا آپ واقعی اس جانور کو حذف کرنا چاہتے ہیں؟"),
        actions: [
          TextButton(
            child: Text(widget.isEnglish ? "Cancel" : "منسوخ"),
            onPressed: () => Navigator.pop(context, false),
          ),
          TextButton(
            child: Text(widget.isEnglish ? "Delete" : "حذف کریں"),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (ok == true) {
      await doc.reference.delete();
    }
  }

  // =========================================================
  //  ADD / EDIT BOTTOM SHEET
  // =========================================================

  void _openAnimalSheet({QueryDocumentSnapshot<Map<String, dynamic>>? doc}) {
    // Reset or prefill
    if (doc == null) {
      _editingDoc = null;
      _tagController.clear();
      _breedController.clear();
      _ageController.clear();
      _selectedType = "Cow";
      _selectedStatus = "Healthy";
      _vaccinated = true;
    } else {
      _editingDoc = doc;
      final data = doc.data();
      _tagController.text = data['tag'] ?? '';
      _breedController.text = data['breed'] ?? '';
      _ageController.text = (data['ageMonths'] ?? '').toString();
      _selectedType = data['type'] ?? 'Cow';
      _selectedStatus = data['status'] ?? 'Healthy';
      _vaccinated = data['vaccinated'] ?? true;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          maxChildSize: 0.9,
          minChildSize: 0.5,
          builder: (_, controller) {
            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
              ),
              child: SingleChildScrollView(
                controller: controller,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 5,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                      Text(
                        widget.isEnglish
                            ? (_editingDoc == null
                                ? "Add New Animal"
                                : "Edit Animal")
                            : (_editingDoc == null
                                ? "نیا جانور شامل کریں"
                                : "جانور میں ترمیم کریں"),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // TAG
                      TextFormField(
                        controller: _tagController,
                        decoration: InputDecoration(
                          labelText: widget.isEnglish
                              ? "Tag / Name"
                              : "نام / ٹیگ",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (v) =>
                            (v == null || v.isEmpty) ? "Required" : null,
                      ),
                      const SizedBox(height: 12),

                      // TYPE
                      DropdownButtonFormField<String>(
                        initialValue: _selectedType,
                        items: const ["Cow", "Buffalo", "Other"]
                            .map((e) =>
                                DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        decoration: InputDecoration(
                          labelText: widget.isEnglish
                              ? "Animal Type"
                              : "جانور کی قسم",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onChanged: (v) =>
                            setState(() => _selectedType = v ?? "Cow"),
                      ),
                      const SizedBox(height: 12),

                      // BREED
                      TextFormField(
                        controller: _breedController,
                        decoration: InputDecoration(
                          labelText:
                              widget.isEnglish ? "Breed" : "نسل (مثلاً ساہیوال)",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          helperText: widget.isEnglish
                              ? "Common in Pakistan: Sahiwal, Red Sindhi, Cholistani, Nili-Ravi, Kundi"
                              : "پاکستان میں عام: ساہیوال، ریڈ سندھی، چولستانی، نیلی راوی، کنڈی",
                        ),
                        validator: (v) =>
                            (v == null || v.isEmpty) ? "Required" : null,
                      ),
                      const SizedBox(height: 12),

                      // AGE
                      TextFormField(
                        controller: _ageController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: widget.isEnglish
                              ? "Age (months)"
                              : "عمر (مہینے)",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return "Required";
                          if (int.tryParse(v) == null) return "Invalid number";
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // STATUS DROPDOWN
                      DropdownButtonFormField<String>(
                        initialValue: _selectedStatus,
                        items: const ["Healthy", "Sick", "Newborn", "Dead"]
                            .map(
                              (e) => DropdownMenuItem(
                                value: e,
                                child: Text(e),
                              ),
                            )
                            .toList(),
                        decoration: InputDecoration(
                          labelText: widget.isEnglish
                              ? "Health Status"
                              : "صحت کی حالت",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onChanged: (v) =>
                            setState(() => _selectedStatus = v ?? "Healthy"),
                      ),
                      const SizedBox(height: 12),

                      // VACCINATED CHECKBOX
                      Row(
                        children: [
                          Checkbox(
                            value: _vaccinated,
                            onChanged: (v) =>
                                setState(() => _vaccinated = v ?? false),
                            activeColor: Colors.green,
                          ),
                          Text(widget.isEnglish
                              ? "Vaccinated"
                              : "ویکسین شدہ"),
                        ],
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
                          onPressed: _saveAnimal,
                          child: Text(widget.isEnglish ? "Save" : "محفوظ کریں"),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveAnimal() async {
    if (!_formKey.currentState!.validate()) return;

    final col = _animalsCollection();
    if (col == null) return;

    final int ageMonths = int.parse(_ageController.text.trim());

    final data = {
      "tag": _tagController.text.trim(),
      "type": _selectedType,
      "breed": _breedController.text.trim(),
      "ageMonths": ageMonths,
      "status": _selectedStatus,
      "vaccinated": _vaccinated,
      "createdAt": FieldValue.serverTimestamp(),
    };

    if (_editingDoc == null) {
      // ADD
      await col.add(data);
    } else {
      // UPDATE
      await _editingDoc!.reference.update(data);
      _editingDoc = null;
    }

    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEnglish
              ? "Animal saved successfully"
              : "جانور کامیابی سے محفوظ ہو گیا",
        ),
      ),
    );
  }

  // =========================================================
  //  TRANSLATION
  // =========================================================

  String translatePeriod(String p) {
    switch (p) {
      case "Today":
        return "آج";
      case "Weekly":
        return "ہفتہ وار";
      case "Monthly":
        return "ماہانہ";
      case "Yearly":
        return "سالانہ";
      default:
        return p;
    }
  }
}
