import 'package:flutter/material.dart';

class AiModuleScreen extends StatefulWidget {
  final bool isEnglish;
  const AiModuleScreen({super.key, required this.isEnglish});

  @override
  State<AiModuleScreen> createState() => _AiModuleScreenState();
}

class _AiModuleScreenState extends State<AiModuleScreen> {
  @override
  Widget build(BuildContext context) {
    final isEnglish = widget.isEnglish;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(isEnglish ? "AI Smart Assistant" : "اے آئی اسمارٹ مددگار"),
        elevation: 0,
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // HEADER
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.deepPurple, Colors.blue],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 40),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      isEnglish
                          ? "AI Features Overview"
                          : "اے آئی فیچرز کا جائزہ",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 25),

            // FYP-2 TITLE
            Text(
              isEnglish ? "Phase 2 (FYP) AI Features" : "فیز 2 (ایف وائی پی) اے آئی فیچرز",
              style: const TextStyle(
                fontSize: 18, 
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            // FYP-2 CARDS
            _aiCard(
              color: Colors.blueAccent,
              title: isEnglish ? "Milk Yield Prediction" : "دودھ پیداوار پیشگوئی",
            ),
            _aiCard(
              color: Colors.deepPurple,
              title: isEnglish ? "Animal Weight Prediction" : "جانور کے وزن کی پیشگوئی",
            ),
            _aiCard(
              color: Colors.green,
              title: isEnglish ? "Feed & Inventory Forecasting" : "فیڈ اور انوینٹری تخمینہ",
            ),

            const SizedBox(height: 30),

            // FUTURE FEATURES TITLE
            Text(
              isEnglish ? "Future AI Features" : "مستقبل کے اے آئی فیچرز",
              style: const TextStyle(
                fontSize: 18, 
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            // FUTURE CARDS
            _aiCard(
              color: Colors.redAccent,
              title: isEnglish ? "Disease Detection (Image Based)" : "بیماری کی شناخت (تصویر سے)",
            ),
            _aiCard(
              color: Colors.orange,
              title: isEnglish ? "Pregnancy Cycle Prediction" : "حمل کے چکر کی پیشگوئی",
            ),
            _aiCard(
              color: Colors.teal,
              title: isEnglish ? "Smart Feed Mix Suggestions" : "سمارٹ فیڈ مکس تجاویز",
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // -------------------------
  // REUSABLE AI CARD
  // -------------------------
  Widget _aiCard({
    required Color color,
    required String title,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),

      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.auto_awesome, color: color, size: 26),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          )
        ],
      ),
    );
  }
}
