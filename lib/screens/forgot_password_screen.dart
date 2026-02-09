import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../widgets/gradient_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final bool isEnglish;

  const ForgotPasswordScreen({super.key, required this.isEnglish});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final FirebaseService service = FirebaseService();
  final email = TextEditingController();

  bool isEnglish = true;

  @override
  void initState() {
    super.initState();
    isEnglish = widget.isEnglish;
  }

  void toggleLang() {
    setState(() => isEnglish = !isEnglish);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff3f6fd),
      body: SafeArea(
        child: Stack(
          children: [
            // BACK BUTTON
            Positioned(
              left: 0,
              top: 0,
              child: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
            ),

            // LANGUAGE BUTTON
            Positioned(
              right: 0,
              top: 0,
              child: TextButton(
                onPressed: toggleLang,
                child: Text(isEnglish ? "اردو" : "EN"),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Spacer(),

                  Image.asset("assets/images/baby_cow.png", height: 120),

                  const SizedBox(height: 20),

                  Text(
                    isEnglish ? "Forgot Password?" : "پاس ورڈ بھول گئے؟",
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    isEnglish
                        ? "Enter your email to receive reset link"
                        : "ری سیٹ لنک حاصل کرنے کے لیے ای میل درج کریں",
                    style: const TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 30),

                  TextField(
                    controller: email,
                    decoration: InputDecoration(
                      labelText: isEnglish ? "Email" : "ای میل",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  GradientButton(
                    text:
                        isEnglish ? "Send Reset Link" : "ری سیٹ لنک بھیجیں",
                    onPressed: _reset,
                  ),

                  const Spacer(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reset() async {
    if (email.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEnglish ? "Enter email" : "ای میل درج کریں"),
        ),
      );
      return;
    }

    await service.sendReset(email.text.trim());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isEnglish
            ? "Reset link sent to email"
            : "ری سیٹ لنک ای میل پر بھیج دیا گیا"),
      ),
    );

    Navigator.pop(context);
  }
}
