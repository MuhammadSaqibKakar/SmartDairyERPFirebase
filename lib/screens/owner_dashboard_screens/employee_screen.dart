import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EmployeesScreen extends StatefulWidget {
  final bool isEnglish;
  const EmployeesScreen({super.key, required this.isEnglish});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  final _taskTitleCtrl = TextEditingController();
  final _taskNoteCtrl = TextEditingController();

  String get _ownerId => _auth.currentUser!.uid;

  TextStyle get _urdu =>
      const TextStyle(fontFamily: "NotoNastaliq");

  @override
  void dispose() {
    _taskTitleCtrl.dispose();
    _taskNoteCtrl.dispose();
    super.dispose();
  }

  // =====================================================
  // MAIN
  // =====================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEnglish ? "Employees" : "ملازمین",
          style: widget.isEnglish ? null : _urdu,
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: StreamBuilder<QuerySnapshot>(
          stream: _firestore
              .collection("users")
              .where("role", isEqualTo: "Worker")
              .where("ownerId", isEqualTo: _ownerId)
              .snapshots(),
          builder: (_, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final docs = snap.data!.docs;

            int total = docs.length;
            int available = docs.where((d) {
              final data = d.data() as Map<String, dynamic>? ?? {};
              return (data["status"] ?? "Available") == "Available";
            }).length;

            int leave = total - available;

            if (docs.isEmpty) {
              return _noEmployeesUI(total, available, leave);
            }

            return _employeesListUI(docs, total, available, leave);
          },
        ),
      ),
    );
  }

  // =====================================================
  // SUMMARY UI
  // =====================================================
  Widget _summaryRow(int total, int available) {
    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            widget.isEnglish ? "Total" : "کل",
            "$total",
            Colors.blue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _summaryCard(
            widget.isEnglish ? "Available" : "دستیاب",
            "$available",
            Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _summaryCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(.9), color.withOpacity(.7)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontFamily: widget.isEnglish ? null : "NotoNastaliq",
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _noEmployeesUI(int total, int available, int leave) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _summaryRow(total, available),
        const SizedBox(height: 16),
        _summaryCard(
          widget.isEnglish ? "On Leave" : "چھٹی پر",
          "$leave",
          Colors.orange,
        ),
        const SizedBox(height: 40),
        Center(
          child: Text(
            widget.isEnglish
                ? "No employees linked.\nWorkers must join using your dairy code."
                : "کوئی ملازم منسلک نہیں۔\nورکرز کو ڈیری کوڈ کے ذریعے شامل ہونا ہوگا۔",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
              fontFamily: widget.isEnglish ? null : "NotoNastaliq",
            ),
          ),
        ),
      ],
    );
  }

  Widget _employeesListUI(
    List<QueryDocumentSnapshot> docs,
    int total,
    int available,
    int leave,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _summaryRow(total, available),
          const SizedBox(height: 16),
          _summaryCard(
            widget.isEnglish ? "On Leave" : "چھٹی پر",
            "$leave",
            Colors.orange,
          ),
          const SizedBox(height: 25),
          Text(
            widget.isEnglish ? "Employee List" : "ملازمین کی فہرست",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: widget.isEnglish ? null : "NotoNastaliq",
            ),
          ),
          const SizedBox(height: 10),
          ...docs.map(_employeeTile).toList(),
        ],
      ),
    );
  }

  // =====================================================
  // EMPLOYEE TILE
  // =====================================================
  Widget _employeeTile(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final name = data["name"] ?? "Unnamed";
    final phone = data["phone"] ?? "";
    final status = data["status"] ?? "Available";

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              status == "Available" ? Colors.green : Colors.orange,
          child: Text(
            name[0].toUpperCase(),
            style: const TextStyle(color: Colors.white),
          ),
        ),
        title: Text(name),
        subtitle: Text(phone),
        trailing: PopupMenuButton<String>(
          onSelected: (v) {
            if (v == "task") _assignTask(doc);
            if (v == "animal") _assignAnimal(doc);
            if (v == "inventory") _assignInventory(doc);
            if (v == "tasks") _viewTasks(doc);
            if (v == "attendance") _viewAttendance(doc);
            if (v == "status") _changeStatus(doc, status);
            if (v == "remove") _unlinkWorker(doc);
          },
          itemBuilder: (_) => [
            _menu("task", widget.isEnglish ? "Assign Task" : "کام تفویض کریں"),
            _menu(
                "animal", widget.isEnglish ? "Assign Animal" : "جانور تفویض کریں"),
            _menu("inventory",
                widget.isEnglish ? "Assign Inventory" : "اسٹاک تفویض کریں"),
            _menu("tasks", widget.isEnglish ? "View Tasks" : "کام دیکھیں"),
            _menu("attendance",
                widget.isEnglish ? "View Attendance" : "حاضری دیکھیں"),
            _menu("status",
                widget.isEnglish ? "Change Status" : "حالت تبدیل کریں"),
            _menu("remove",
                widget.isEnglish ? "Remove from Dairy" : "ڈیری سے ہٹائیں",
                red: true),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _menu(String v, String t, {bool red = false}) =>
      PopupMenuItem(
        value: v,
        child: Text(
          t,
          style: TextStyle(
            color: red ? Colors.red : Colors.black,
            fontFamily: widget.isEnglish ? null : "NotoNastaliq",
          ),
        ),
      );

  // =====================================================
  // ASSIGN TASK
  // =====================================================
  void _assignTask(DocumentSnapshot worker) {
    _taskTitleCtrl.clear();
    _taskNoteCtrl.clear();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.isEnglish ? "Assign Task" : "کام تفویض کریں",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: widget.isEnglish ? null : "NotoNastaliq",
              ),
            ),
            TextField(
              controller: _taskTitleCtrl,
              decoration: InputDecoration(
                labelText:
                    widget.isEnglish ? "Task Title" : "کام کا عنوان",
              ),
            ),
            TextField(
              controller: _taskNoteCtrl,
              decoration: InputDecoration(
                labelText:
                    widget.isEnglish ? "Task Details" : "کام کی تفصیل",
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await _firestore.collection("tasks").add({
                  "title": _taskTitleCtrl.text,
                  "note": _taskNoteCtrl.text,
                  "workerId": worker.id,
                  "workerName": worker["name"],
                  "ownerId": _ownerId,
                  "status": "pending",
                  "createdAt": FieldValue.serverTimestamp(),
                });
                Navigator.pop(context);
              },
              child: Text(widget.isEnglish ? "Save Task" : "محفوظ کریں"),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // ASSIGN / REMOVE ANIMAL
  // =====================================================
  void _assignAnimal(DocumentSnapshot worker) {
    _assignGeneric(
      title: widget.isEnglish
          ? "Assign / Remove Animal"
          : "جانور تفویض / ہٹائیں",
      icon: Icons.pets,
      workerId: worker.id,
      collection: _firestore
          .collection("users")
          .doc(_ownerId)
          .collection("animals"),
      titleKey: "tag",
      subtitleKey: "breed",
    );
  }

  // =====================================================
  // ASSIGN / REMOVE INVENTORY
  // =====================================================
  void _assignInventory(DocumentSnapshot worker) {
    _assignGeneric(
      title: widget.isEnglish
          ? "Assign / Remove Inventory"
          : "اسٹاک تفویض / ہٹائیں",
      icon: Icons.inventory,
      workerId: worker.id,
      collection: _firestore
          .collection("users")
          .doc(_ownerId)
          .collection("inventory"),
      titleKey: "name",
      subtitleKey: "quantity",
    );
  }

  // =====================================================
  // GENERIC ASSIGN SHEET (UNCHANGED LOGIC)
  // =====================================================
  void _assignGeneric({
    required String title,
    required IconData icon,
    required String workerId,
    required CollectionReference collection,
    required String titleKey,
    required String subtitleKey,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(icon, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: widget.isEnglish ? null : "NotoNastaliq",
                  ),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: collection.snapshots(),
                builder: (_, snap) {
                  if (!snap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator());
                  }

                  final docs = snap.data!.docs.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final assigned = data["assignedToWorkerId"];
                    return assigned == null || assigned == workerId;
                  }).toList();

                  if (docs.isEmpty) {
                    return Center(
                      child: Text(
                        widget.isEnglish
                            ? "Nothing available"
                            : "کچھ دستیاب نہیں",
                        style: TextStyle(
                            fontFamily: widget.isEnglish
                                ? null
                                : "NotoNastaliq"),
                      ),
                    );
                  }

                  return ListView(
                    children: docs.map((d) {
                      final data = d.data() as Map<String, dynamic>;
                      final assigned =
                          data["assignedToWorkerId"] == workerId;

                      return Card(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        child: CheckboxListTile(
                          value: assigned,
                          title: Text(data[titleKey].toString()),
                          subtitle: Text(data[subtitleKey].toString()),
                          onChanged: (v) {
                            d.reference.update({
                              "assignedToWorkerId": v! ? workerId : null
                            });
                          },
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // VIEW TASKS
  // =====================================================
  void _viewTasks(DocumentSnapshot worker) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection("tasks")
            .where("workerId", isEqualTo: worker.id)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data!.docs;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: docs.isEmpty
                ? [
                    Center(
                      child: Text(widget.isEnglish
                          ? "No tasks"
                          : "کوئی کام نہیں"),
                    )
                  ]
                : docs.map((d) {
                    final data = d.data() as Map<String, dynamic>;
                    return ListTile(
                      title: Text(data["title"]),
                      subtitle: Text(data["note"] ?? ""),
                      trailing: Text(data["status"]),
                    );
                  }).toList(),
          );
        },
      ),
    );
  }

  // =====================================================
  // VIEW ATTENDANCE
  // =====================================================
  void _viewAttendance(DocumentSnapshot worker) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection("attendance")
            .doc(_ownerId)
            .collection(worker.id)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data!.docs;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: docs.isEmpty
                ? [
                    Center(
                      child: Text(widget.isEnglish
                          ? "No attendance"
                          : "کوئی حاضری نہیں"),
                    )
                  ]
                : docs.map((d) {
                    final present = d["present"] ?? false;
                    return ListTile(
                      title: Text(d.id),
                      trailing: Icon(
                        present ? Icons.check : Icons.close,
                        color: present ? Colors.green : Colors.red,
                      ),
                    );
                  }).toList(),
          );
        },
      ),
    );
  }

  // =====================================================
  // CHANGE STATUS
  // =====================================================
  void _changeStatus(DocumentSnapshot w, String current) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          widget.isEnglish ? "Change Status" : "حالت تبدیل کریں",
          style: widget.isEnglish ? null : _urdu,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ["Available", "On Leave"].map((s) {
            final label = widget.isEnglish
                ? s
                : (s == "Available" ? "دستیاب" : "چھٹی پر");
            return ListTile(
              title: Text(label,
                  style: widget.isEnglish ? null : _urdu),
              trailing: s == current
                  ? const Icon(Icons.check, color: Colors.green)
                  : null,
              onTap: () async {
                await w.reference.update({"status": s});
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  // =====================================================
  // REMOVE WORKER
  // =====================================================
  Future<void> _unlinkWorker(DocumentSnapshot w) async {
    await w.reference.update({"ownerId": null});
  }
}
