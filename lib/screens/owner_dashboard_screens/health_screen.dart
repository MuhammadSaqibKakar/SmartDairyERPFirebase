import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'owner_chat_screen.dart';

class HealthScreen extends StatefulWidget {
  final bool isEnglish;
  const HealthScreen({super.key, required this.isEnglish});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  String get _ownerId => _auth.currentUser!.uid;
  String _getRoomId(String ownerId, String vetId) {
    return ownerId.hashCode <= vetId.hashCode
        ? '${ownerId}_$vetId'
        : '${vetId}_$ownerId';
  }

  TextStyle get _urdu => const TextStyle(fontFamily: 'NotoNastaliq');
  String t(String en, String ur) => widget.isEnglish ? en : ur;

  final _dateFmtCard = DateFormat('dd MMM');
  final _dateFmtLog = DateFormat('dd MMM yyyy, hh:mm a');

  // Owner → Vet
  final _msgCtrl = TextEditingController();
  final _apptAnimalCtrl = TextEditingController();
  final _apptIssueCtrl = TextEditingController();
  DateTime _apptDT = DateTime.now();

  // Animal Actions
  final _noteCtrl = TextEditingController();
  final _medCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  DateTime _pickDate = DateTime.now();

  @override
  void dispose() {
    _msgCtrl.dispose();
    _apptAnimalCtrl.dispose();
    _apptIssueCtrl.dispose();
    _noteCtrl.dispose();
    _medCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  // ========================= MAIN =========================

  @override
  Widget build(BuildContext context) {
    final animalsStream = _firestore
        .collection('users')
        .doc(_ownerId)
        .collection('animals')
        .snapshots();

    final vetsStream = _firestore
        .collection('users')
        .where('role', isEqualTo: 'Vet')
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: Text(t('Health', 'صحت'), style: widget.isEnglish ? null : _urdu),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: animalsStream,
        builder: (_, snap) {
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;

          int total = docs.length, healthy = 0, sick = 0, dead = 0, vax = 0;
          for (final d in docs) {
            final s = (d['status'] ?? 'Healthy').toString();
            if (s == 'Healthy') healthy++;
            if (s == 'Sick') sick++;
            if (s == 'Dead') dead++;
            if (d['vaccinated'] == true) vax++;
          }
          final notVax = total - vax;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _summaryCard(
                        t('Total', 'کل'),
                        total,
                        const Color(0xFF5456F9),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _summaryCard(
                        t('Healthy', 'صحت مند'),
                        healthy,
                        const Color(0xFF34B13C),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _summaryCard(
                        t('Sick', 'بیمار'),
                        sick,
                        const Color(0xFFBC2B2B),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _summaryCard(
                        t('Dead', 'مر گیا'),
                        dead,
                        const Color(0xFF37434D),
                      ),
                    ),
                  ],
                ),

                // ✅ NEW: Vaccinated + Not Vaccinated cards
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _summaryCard(
                        t('Vaccinated', 'ویکسین ہو چکی'),
                        vax,
                        const Color(0xFF0E9F6E),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _summaryCard(
                        t('Not Vaccinated', 'ویکسین نہیں ہوئی'),
                        notVax,
                        const Color(0xFFF59E0B),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                Text(
                  t('Animal Health Records', 'جانوروں کا صحت ریکارڈ'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                if (docs.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Text(
                        t('No animals found.', 'کوئی جانور موجود نہیں۔'),
                        style: TextStyle(
                          color: Colors.grey,
                          fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                        ),
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: docs.length,
                    itemBuilder: (_, i) => _animalTile(docs[i]),
                  ),

                const SizedBox(height: 30),

                Text(
                  t('Veterinary Experts', 'ماہر ویٹرنری ڈاکٹرز'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                StreamBuilder<QuerySnapshot>(
                  stream: vetsStream,
                  builder: (_, vSnap) {
                    if (!vSnap.hasData)
                      return const Center(child: CircularProgressIndicator());
                    final vets = vSnap.data!.docs;
                    if (vets.isEmpty) {
                      return Text(
                        t(
                          'No vets registered yet.',
                          'ابھی کوئی ویٹرنری رجسٹر نہیں ہوا۔',
                        ),
                        style: TextStyle(
                          color: Colors.grey,
                          fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                        ),
                      );
                    }
                    return Column(children: vets.map(_vetCard).toList());
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
  // ========================= CREATE APPOINTMENT (ROOT COLLECTION) =========================

  Future<void> _sendAppointment({
    required String vetId,
    required String animalId,
    required String issue,
    required DateTime preferredDT,
  }) async {
    final ownerId = FirebaseAuth.instance.currentUser!.uid;
    final fs = FirebaseFirestore.instance;

    final ownerDoc = await fs.collection('users').doc(ownerId).get();
    final owner = ownerDoc.data() ?? {};

    await fs.collection('appointments').add({
      // vet
      'vetId': vetId,

      // owner
      'ownerId': ownerId,
      'ownerName': owner['name'] ?? 'Owner',
      'ownerPhone': owner['phone'] ?? '',

      // appointment
      'animalId': animalId,
      'issue': issue,
      'preferredDateTime': Timestamp.fromDate(preferredDT),

      // system
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // ========================= SUMMARY =========================

  Widget _summaryCard(String title, int value, Color color) {
    return Container(
      height: 92,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(.9), color.withOpacity(.6)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
              fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
            ),
          ),
          const Spacer(),
          Text(
            '$value',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ========================= ANIMAL TILE + HISTORY =========================

  Widget _animalTile(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    final tag = (d['tag'] ?? '').toString();
    final type = (d['type'] ?? '').toString();
    final status = (d['status'] ?? 'Healthy').toString();
    final vaccinated = d['vaccinated'] == true;
    final dewormed = d['dewormed'] == true;

    final stripColor = status == 'Dead'
        ? Colors.grey
        : status == 'Sick'
        ? Colors.red
        : Colors.green;

    return InkWell(
      onTap: () => _openAnimalHistory(doc),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 132,
              decoration: BoxDecoration(
                color: stripColor,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(18),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tag,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            fontFamily: widget.isEnglish
                                ? null
                                : 'NotoNastaliq',
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: stripColor.withOpacity(.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              color: stripColor,
                              fontSize: 12,
                              fontFamily: widget.isEnglish
                                  ? null
                                  : 'NotoNastaliq',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      type,
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                      ),
                    ),
                    const SizedBox(height: 8),

                    Text(
                      dewormed
                          ? t('Dewormed', 'کیڑے مار دوا ہو چکی')
                          : t('Not Dewormed', 'کیڑے مار دوا نہیں ہوئی'),
                      style: TextStyle(
                        color: dewormed ? Colors.green : Colors.red,
                        fontSize: 12,
                        fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      vaccinated
                          ? t('Vaccinated', 'ویکسین ہو چکی')
                          : t('Not Vaccinated', 'ویکسین نہیں ہوئی'),
                      style: TextStyle(
                        color: vaccinated ? Colors.green : Colors.red,
                        fontSize: 12,
                        fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                      ),
                    ),

                    const SizedBox(height: 12),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (status != 'Dead')
                          _pillBtn(
                            Icons.sick,
                            t('Sick', 'بیمار'),
                            Colors.red,
                            () => _openSickSheet(doc),
                          ),
                        if (status != 'Dead')
                          _pillBtn(
                            Icons.bug_report,
                            t('Deworm', 'کیڑے مار دوا'),
                            Colors.teal,
                            () => _openDewormSheet(doc),
                          ),
                        if (status != 'Dead')
                          _pillBtn(
                            Icons.vaccines,
                            t('Vaccinate', 'ویکسین'),
                            Colors.green,
                            () => _openVaccineSheet(doc),
                          ),
                        if (status == 'Sick')
                          _pillBtn(
                            Icons.check_circle,
                            t('Recover', 'ٹھیک'),
                            Colors.blue,
                            () =>
                                _setStatus(doc, 'Healthy', logType: 'recover'),
                          ),
                        if (status != 'Dead')
                          _pillBtn(
                            Icons.close,
                            t('Dead', 'مر گیا'),
                            Colors.grey,
                            () => _setStatus(doc, 'Dead', logType: 'dead'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pillBtn(IconData i, String t, Color c, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: c.withOpacity(.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.withOpacity(.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(i, size: 16, color: c),
            const SizedBox(width: 6),
            Text(
              t,
              style: TextStyle(
                fontSize: 12,
                color: c,
                fontWeight: FontWeight.w600,
                fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ HISTORY SHEET (tap animal)
  void _openAnimalHistory(DocumentSnapshot animalDoc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t('Health History', 'صحت کی ہسٹری'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: animalDoc.reference
                        .collection('health_logs')
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (_, snap) {
                      if (!snap.hasData)
                        return const Center(child: CircularProgressIndicator());
                      final logs = snap.data!.docs;
                      if (logs.isEmpty) {
                        return Center(
                          child: Text(
                            t(
                              'No history yet.',
                              'ابھی کوئی ریکارڈ موجود نہیں۔',
                            ),
                            style: TextStyle(
                              color: Colors.grey,
                              fontFamily: widget.isEnglish
                                  ? null
                                  : 'NotoNastaliq',
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        itemCount: logs.length,
                        separatorBuilder: (_, __) => const Divider(height: 18),
                        itemBuilder: (_, i) {
                          final m = logs[i].data() as Map<String, dynamic>;
                          final type = (m['type'] ?? '').toString();
                          final title = (m['title'] ?? type).toString();
                          final note = (m['note'] ?? '').toString();
                          final ts = m['createdAt'] as Timestamp?;
                          final when = ts == null
                              ? ''
                              : _dateFmtLog.format(ts.toDate());
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: _logIcon(type),
                            title: Text(
                              title,
                              style: TextStyle(
                                fontFamily: widget.isEnglish
                                    ? null
                                    : 'NotoNastaliq',
                              ),
                            ),
                            subtitle: Text(
                              note.isEmpty ? when : '$when\n$note',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontFamily: widget.isEnglish
                                    ? null
                                    : 'NotoNastaliq',
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _logIcon(String type) {
    IconData icon = Icons.info_outline;
    Color c = Colors.blueGrey;
    if (type == 'vaccine') {
      icon = Icons.vaccines;
      c = Colors.green;
    }
    if (type == 'deworm') {
      icon = Icons.bug_report;
      c = Colors.teal;
    }
    if (type == 'sick') {
      icon = Icons.sick;
      c = Colors.red;
    }
    if (type == 'recover') {
      icon = Icons.check_circle;
      c = Colors.blue;
    }
    if (type == 'dead') {
      icon = Icons.close;
      c = Colors.grey;
    }
    return CircleAvatar(
      radius: 18,
      backgroundColor: c.withOpacity(.12),
      child: Icon(icon, color: c, size: 18),
    );
  }

  // ========================= ACTIONS SAVE + LOG =========================

  Future<void> _addLog(
    DocumentSnapshot doc, {
    required String type,
    required String title,
    String note = '',
  }) async {
    await doc.reference.collection('health_logs').add({
      'type': type,
      'title': title,
      'note': note,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _setStatus(
    DocumentSnapshot doc,
    String status, {
    required String logType,
  }) async {
    await doc.reference.update({'status': status});
    await _addLog(
      doc,
      type: logType,
      title: t('Status: $status', 'اسٹیٹس: $status'),
    );
    if (mounted) _showSnack(t('Updated', 'اپڈیٹ ہوگیا'));
  }

  // ========================= SICK / VAX / DEWORM SHEETS =========================

  void _openSickSheet(DocumentSnapshot doc) {
    _noteCtrl.clear();
    _medCtrl.clear();
    _simpleSheet(
      title: t('Mark as Sick', 'بیمار مارک کریں'),
      fields: [
        _field(
          _noteCtrl,
          t('Sickness details', 'بیماری کی تفصیل'),
          maxLines: 3,
        ),
        _field(_medCtrl, t('Medicine / Dose', 'دوائی / خوراک'), maxLines: 2),
      ],
      btnText: t('Save', 'محفوظ کریں'),
      btnColor: Colors.red.shade700,
      onSave: () async {
        final note = _noteCtrl.text.trim();
        final dose = _medCtrl.text.trim();
        await doc.reference.update({
          'status': 'Sick',
          'lastSicknessNote': note,
          'lastDoseNote': dose,
          'lastSickDate': DateTime.now().toIso8601String(),
        });
        await _addLog(
          doc,
          type: 'sick',
          title: t('Marked Sick', 'بیمار مارک کیا'),
          note: 'Note: $note\nDose: $dose'.trim(),
        );
        if (mounted) Navigator.pop(context);
        _showSnack(t('Marked as Sick', 'بیمار مارک ہوگیا'));
      },
    );
  }

  void _openVaccineSheet(DocumentSnapshot doc) {
    _nameCtrl.clear();
    _pickDate = DateTime.now();
    _simpleSheet(
      title: t('Add Vaccination', 'ویکسین شامل کریں'),
      fields: [
        _field(_nameCtrl, t('Vaccine name', 'ویکسین کا نام')),
        _dateRow(
          label: t('Date', 'تاریخ'),
          getText: () => _dateFmtCard.format(_pickDate),
          onPick: () async {
            final p = await showDatePicker(
              context: context,
              initialDate: _pickDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (p != null) setState(() => _pickDate = p);
          },
        ),
      ],
      btnText: t('Save', 'محفوظ کریں'),
      btnColor: Colors.green.shade700,
      onSave: () async {
        final name = _nameCtrl.text.trim();
        await doc.reference.update({
          'vaccinated': true,
          'lastVaccineName': name,
          'lastVaccineDate': _pickDate.toIso8601String(),
        });
        await _addLog(
          doc,
          type: 'vaccine',
          title: t('Vaccinated', 'ویکسین لگائی'),
          note: 'Vaccine: $name',
        );
        if (mounted) Navigator.pop(context);
        _showSnack(t('Vaccination saved', 'ویکسین محفوظ ہوگئی'));
      },
    );
  }

  void _openDewormSheet(DocumentSnapshot doc) {
    _nameCtrl.clear();
    _pickDate = DateTime.now();
    _simpleSheet(
      title: t('Add Deworming', 'کیڑے مار دوا شامل کریں'),
      fields: [
        _field(_nameCtrl, t('Medicine name', 'دوائی کا نام')),
        _dateRow(
          label: t('Date', 'تاریخ'),
          getText: () => _dateFmtCard.format(_pickDate),
          onPick: () async {
            final p = await showDatePicker(
              context: context,
              initialDate: _pickDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (p != null) setState(() => _pickDate = p);
          },
        ),
      ],
      btnText: t('Save', 'محفوظ کریں'),
      btnColor: Colors.teal.shade700,
      onSave: () async {
        final name = _nameCtrl.text.trim();
        await doc.reference.update({
          'dewormed': true,
          'lastDewormName': name,
          'lastDewormDate': _pickDate.toIso8601String(),
        });
        await _addLog(
          doc,
          type: 'deworm',
          title: t('Dewormed', 'کیڑے مار دوا دی'),
          note: 'Medicine: $name',
        );
        if (mounted) Navigator.pop(context);
        _showSnack(t('Deworming saved', 'کیڑے مار دوا محفوظ ہوگئی'));
      },
    );
  }

  // compact reusable sheet
  void _simpleSheet({
    required String title,
    required List<Widget> fields,
    required String btnText,
    required Color btnColor,
    required Future<void> Function() onSave,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.62,
        maxChildSize: 0.92,
        minChildSize: 0.45,
        builder: (_, controller) => Container(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            top: 14,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          child: SingleChildScrollView(
            controller: controller,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                  ),
                ),
                const SizedBox(height: 14),
                ...fields,
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    backgroundColor: btnColor,
                  ),
                  onPressed: () async => onSave(),
                  child: Text(
                    btnText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label, {int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  Widget _dateRow({
    required String label,
    required String Function() getText,
    required VoidCallback onPick,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.event, color: Colors.blueGrey),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$label: ${getText()}',
              style: TextStyle(
                fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
              ),
            ),
          ),
          TextButton(onPressed: onPick, child: Text(t('Change', 'تبدیل کریں'))),
        ],
      ),
    );
  }

  // ========================= VETS (NO EMERGENCY) =========================

  Widget _vetCard(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    final vetId = doc.id;
    final name = d['name']?.toString() ?? t('Vet', 'ویٹ');
    final city = d['city']?.toString() ?? '';
    final phone = d['phone']?.toString() ?? '';
    final rating = (d['rating'] ?? 0).toDouble();
    final whats = d['whatsapp']?.toString() ?? phone;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.blueGrey.withOpacity(.12),
                child: const Icon(
                  Icons.medical_services,
                  color: Colors.blueGrey,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                      ),
                    ),
                    if (city.isNotEmpty)
                      Text(
                        city,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                        ),
                      ),
                    if (phone.isNotEmpty)
                      Text(
                        '${t("Phone", "فون")}: $phone',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.star, size: 18, color: Colors.amber),
                  const SizedBox(width: 2),
                  Text(rating.toStringAsFixed(1)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 3.4,
            ),
            children: [
              _vetBtn(
                icon: Icons.chat_bubble_outline,
                label: t('Message', 'پیغام'),
                onTap: () {
                  final roomId = _getRoomId(_ownerId, vetId);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OwnerChatScreen(
                        roomId: roomId,
                        vetName: name,
                        isEnglish: widget.isEnglish,
                      ),
                    ),
                  );
                },
              ),

              _vetBtn(
                icon: Icons.calendar_month,
                label: t('Appointment', 'اپائنٹمنٹ'),
                onTap: () => _openAppointmentSheet(vetId, name),
              ),
              _vetBtn(
                icon: Icons.call,
                label: t('Call', 'کال'),
                onTap: () => _callPhone(phone),
              ),
              _vetBtnImage(
                imagePath: 'assets/images/whatsapp.png',
                label: 'WhatsApp',
                onTap: () => _openWhatsApp(whats),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _vetBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withOpacity(.06)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Colors.blueGrey),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.blueGrey,
                  fontWeight: FontWeight.w600,
                  fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vetBtnImage({
    required String imagePath,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withOpacity(.06)),
        ),
        child: Row(
          children: [
            Image.asset(imagePath, height: 18, width: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.blueGrey,
                  fontWeight: FontWeight.w600,
                  fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ========================= SEND TO VET (STORE UNDER THAT VET) =========================

  Future<Map<String, String>> _getOwnerInfo() async {
    final doc = await _firestore.collection('users').doc(_ownerId).get();
    final data = doc.data() ?? {};
    return {
      'name': data['name']?.toString() ?? 'Owner',
      'phone': data['phone']?.toString() ?? '',
    };
  }

  Future<void> _openMessageSheet(String vetId, String vetName) async {
    _msgCtrl.clear();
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
          top: 18,
          bottom: MediaQuery.of(context).viewInsets.bottom + 18,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t('Message Vet', 'ویٹ کو پیغام'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              vetName,
              style: TextStyle(
                color: Colors.grey,
                fontFamily: widget.isEnglish ? null : 'NotoNastaliq',
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _msgCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: t('Type message...', 'پیغام لکھیں...'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                backgroundColor: Colors.blueGrey,
              ),
              onPressed: () async {
                final msg = _msgCtrl.text.trim();
                if (msg.isEmpty) return;

                final owner = await _getOwnerInfo();
                final roomId = _getRoomId(_ownerId, vetId);
                final now = FieldValue.serverTimestamp();

                final roomRef = _firestore.collection('chatRooms').doc(roomId);

                // 1️⃣ Create / update chat room
                await roomRef.set({
                  'roomId': roomId,
                  'vetId': vetId,
                  'vetName': vetName,
                  'ownerId': _ownerId,
                  'ownerName': owner['name'],
                  'lastMessage': msg,
                  'lastMessageTime': now,
                }, SetOptions(merge: true));

                // 2️⃣ Add message
                await roomRef.collection('messages').add({
                  'senderId': _ownerId,
                  'senderRole': 'owner',
                  'text': msg,
                  'imageUrl': null,
                  'createdAt': now,
                  'edited': false,
                  'deleted': false,
                });

                _msgCtrl.clear();
                if (mounted) Navigator.pop(context);
                _showSnack(t('Message sent', 'پیغام بھیج دیا گیا'));
              },

              child: Text(
                t('Send Message', 'پیغام بھیجیں'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAppointmentSheet(String vetId, String vetName) async {
    _apptAnimalCtrl.clear();
    _apptIssueCtrl.clear();
    _apptDT = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (context, setSt) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 18,
            bottom: MediaQuery.of(context).viewInsets.bottom + 18,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t('Book Appointment', 'اپائنٹمنٹ بک کریں'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(vetName, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 14),
              TextField(
                controller: _apptAnimalCtrl,
                decoration: InputDecoration(
                  labelText: t(
                    'Animal Tag (optional)',
                    'جانور کا ٹیگ (اختیاری)',
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _apptIssueCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: t('Problem / Issue', 'مسئلہ / شکایت'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.schedule, color: Colors.blueGrey),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        DateFormat('dd MMM, hh:mm a').format(_apptDT),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ========================= PHONE / WHATSAPP =========================

  Future<void> _callPhone(String phone) async {
    if (phone.isEmpty) {
      _showSnack(t('No phone number set', 'فون نمبر موجود نہیں'));
      return;
    }
    final uri = Uri.parse('tel:$phone');
    if (!await launchUrl(uri)) {
      _showSnack(t('Cannot place call', 'کال نہیں ہو سکی'));
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    if (phone.isEmpty) {
      _showSnack(t('No WhatsApp number set', 'واٹس ایپ نمبر موجود نہیں'));
      return;
    }
    final uri = Uri.parse('https://wa.me/$phone');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _showSnack(t('Cannot open WhatsApp', 'واٹس ایپ نہیں کھل سکا'));
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
