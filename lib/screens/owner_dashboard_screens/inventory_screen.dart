import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class InventoryScreen extends StatefulWidget {
  final bool isEnglish;
  const InventoryScreen({super.key, required this.isEnglish});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final userId = FirebaseAuth.instance.currentUser!.uid;

  // Form controllers
  final _formKey = GlobalKey<FormState>();
  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController qtyCtrl = TextEditingController();
  DateTime? expiryDate;

  String selectedCategory = "Feed";
  String selectedUnit = "kg";

  DocumentSnapshot? _editingDoc; // FIXED TYPE (safe)

  @override
  void dispose() {
    nameCtrl.dispose();
    qtyCtrl.dispose();
    super.dispose();
  }

  // Category → Unit mapping
  final Map<String, String> unitMap = {
    "Feed": "kg",
    "Medicine": "packets",
    "Cleaning Items": "pieces",
    "Milking Items": "pieces",
    "Tools": "pieces",
    "Other": "pieces",
  };

  @override
  Widget build(BuildContext context) {
    final itemsRef = FirebaseFirestore.instance
        .collection("users")
        .doc(userId)
        .collection("inventory")
        .orderBy("createdAt", descending: true);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEnglish ? "Inventory" : "اسٹاک"),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openItemSheet(),
        label: Text(widget.isEnglish ? "Add Item" : "آئٹم شامل کریں"),
        icon: const Icon(Icons.add),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: itemsRef.snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data!.docs;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                if (docs.isNotEmpty) _buildInventoryGraph(docs),

                const SizedBox(height: 20),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.isEnglish ? "Items" : "آئٹمز",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                ...docs.map((d) => _itemTile(d)).toList(),
              ],
            ),
          );
        },
      ),
    );
  }

  // ========================= GRAPH ================================

  Widget _buildInventoryGraph(List<QueryDocumentSnapshot> docs) {
    Map<String, double> categoryTotals = {
      "Feed": 0,
      "Medicine": 0,
      "Cleaning Items": 0,
      "Milking Items": 0,
      "Tools": 0,
      "Other": 0,
    };

    for (var d in docs) {
      final data = d.data() as Map<String, dynamic>;
      categoryTotals[data["category"]] =
          categoryTotals[data["category"]]! +
          double.tryParse(data["quantity"].toString())!;
    }

    return Container(
      height: 240,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: BarChart(
        BarChartData(
          barGroups: _buildBarGroups(categoryTotals),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  int index = value.toInt();

                  // Prevent FLChart from crashing when index is out of range
                  if (index < 0 || index >= categoryTotals.keys.length) {
                    return const SizedBox();
                  }

                  return Text(
                    categoryTotals.keys.elementAt(index),
                    style: const TextStyle(fontSize: 10),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<BarChartGroupData> _buildBarGroups(Map<String, double> data) {
    List<BarChartGroupData> groups = [];
    int index = 0;

    data.forEach((key, value) {
      groups.add(
        BarChartGroupData(
          x: index,
          barRods: [
            BarChartRodData(
              toY: value,
              width: 18,
              gradient: const LinearGradient(
                colors: [Colors.blue, Colors.purple],
              ),
            ),
          ],
        ),
      );
      index++;
    });

    return groups;
  }

  // ========================= ITEM TILE ================================

  Widget _itemTile(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        title: Text("${data['name']} (${data['category']})"),
        subtitle: Text(
          "${data['quantity']} ${data['unit']}\n"
          "Expiry: ${data['expiry'] ?? 'N/A'}",
        ),
        trailing: PopupMenuButton(
          onSelected: (v) {
            if (v == "edit") _openItemSheet(doc: doc);
            if (v == "delete") _deleteItem(doc.id);
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: "edit",
              child: Text(widget.isEnglish ? "Edit" : "ترمیم"),
            ),
            PopupMenuItem(
              value: "delete",
              child: Text(widget.isEnglish ? "Delete" : "حذف"),
            ),
          ],
        ),
      ),
    );
  }

  // ========================= ADD / EDIT SHEET ================================

  void _openItemSheet({DocumentSnapshot? doc}) {
    if (doc != null) {
      final data = doc.data() as Map<String, dynamic>;
      _editingDoc = doc;
      nameCtrl.text = data["name"];
      qtyCtrl.text = data["quantity"].toString();
      selectedCategory = data["category"];
      selectedUnit = data["unit"];
      expiryDate = data["expiry"] != null
          ? DateFormat("yyyy-MM-dd").parse(data["expiry"])
          : null;
    } else {
      _editingDoc = null;
      nameCtrl.clear();
      qtyCtrl.clear();
      expiryDate = null;
      selectedCategory = "Feed";
      selectedUnit = "kg";
    }

    setState(() {});

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (_, controller) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
            ),
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              controller: controller,
              child: Form(
                key: _formKey,
                child: Column(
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
                          ? (_editingDoc == null ? "Add Item" : "Edit Item")
                          : (_editingDoc == null ? "نیا آئٹم" : "آئٹم ترمیم"),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // NAME
                    TextFormField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: widget.isEnglish
                            ? "Item Name"
                            : "آئٹم کا نام",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (v) => v!.isEmpty ? "Required" : null,
                    ),

                    const SizedBox(height: 12),

                    // CATEGORY DROPDOWN
                    DropdownButtonFormField(
                      initialValue: selectedCategory,
                      items: unitMap.keys
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                      onChanged: (v) {
                        setState(() {
                          selectedCategory = v.toString();
                          selectedUnit = unitMap[selectedCategory]!;
                        });
                      },
                      decoration: InputDecoration(
                        labelText: widget.isEnglish ? "Category" : "زمرہ",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // QUANTITY
                    TextFormField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: widget.isEnglish ? "Quantity" : "مقدار",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (v) => v!.isEmpty ? "Required" : null,
                    ),

                    const SizedBox(height: 12),

                    // EXPIRY DATE
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        expiryDate == null
                            ? (widget.isEnglish
                                  ? "Select Expiry Date"
                                  : "ایکسپائری تاریخ منتخب کریں")
                            : "Expiry: ${DateFormat('yyyy-MM-dd').format(expiryDate!)}",
                      ),
                      trailing: Icon(Icons.calendar_month),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                          initialDate: expiryDate ?? DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() => expiryDate = picked);
                        }
                      },
                    ),

                    const SizedBox(height: 20),

                    // SAVE
                    ElevatedButton(
                      onPressed: _saveItem,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(widget.isEnglish ? "Save" : "محفوظ کریں"),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ========================= SAVE TO FIRESTORE ================================

  void _saveItem() async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      "name": nameCtrl.text.trim(),
      "category": selectedCategory,
      "quantity": qtyCtrl.text.trim(),
      "unit": selectedUnit,
      "expiry": expiryDate != null
          ? DateFormat('yyyy-MM-dd').format(expiryDate!)
          : null,
      "createdAt": _editingDoc == null
          ? FieldValue.serverTimestamp()
          : ((_editingDoc!.data() as Map<String, dynamic>)['createdAt'] ??
                FieldValue.serverTimestamp()),
      "updatedAt": FieldValue.serverTimestamp(),
    };

    final ref = FirebaseFirestore.instance
        .collection("users")
        .doc(userId)
        .collection("inventory");

    if (_editingDoc == null) {
      await ref.add(data);
    } else {
      await ref.doc(_editingDoc!.id).update(data);
    }

    Navigator.pop(context);
  }

  // ========================= DELETE ================================

  void _deleteItem(String id) async {
    final ref = FirebaseFirestore.instance
        .collection("users")
        .doc(userId)
        .collection("inventory");

    await ref.doc(id).delete();
  }
}
