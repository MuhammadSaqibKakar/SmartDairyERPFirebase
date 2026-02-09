import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dropdown_search/dropdown_search.dart';

import '../widgets/gradient_button.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  final bool isEnglish;

  const RegisterScreen({super.key, required this.isEnglish});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  bool isEnglish = true;

  final _formKey = GlobalKey<FormState>();

  final email = TextEditingController();
  final pass = TextEditingController();
  final name = TextEditingController();
  final phone = TextEditingController();

  // OWNER
  final dairyNameCtrl = TextEditingController();

  // WORKER
  final dairyCodeCtrl = TextEditingController();

  String? selectedCity;
  String role = "Owner";
  bool showPassword = false;

  @override
  void initState() {
    super.initState();
    isEnglish = widget.isEnglish;
  }

  void toggleLang() => setState(() => isEnglish = !isEnglish);

  String generateDairyCode() {
    final random = DateTime.now().millisecondsSinceEpoch.remainder(999999);
    return "DA-${random.toString().padLeft(6, '0')}";
  }

  // List of Pakistan Cities
  final List<String> pkCities = [
    "Karachi",
    "Lahore",
    "Islamabad",
    "Rawalpindi",
    "Peshawar",
    "Quetta",
    "Faisalabad",
    "Multan",
    "Sialkot",
    "Hyderabad",
    "Bahawalpur",
    "Sargodha",
    "Gujranwala",
    "Sukkur",
    "Larkana",
    "Sheikhupura",
    "Mardan",
    "Abbottabad",
    "Wah Cantt",
    "Mirpur",
    "Gwadar",
    "Chitral",
    "Attock",
    "Chiniot",
    "Jhelum",
    "Muzaffargarh",
    "Narowal",
    "Okara",
    "Rahim Yar Khan",
    "Kasur",
    "Khanewal",
    "Sahiwal",
    "Dera Ghazi Khan",
    "Kotli",
    "Mirpur Khas",
    "Jacobabad",
    "Hub",
    "Charsadda",
    "Nowshera",
    "Swat",
    "Mingora"
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff3f6fd),
      body: SafeArea(
        child: Column(
          children: [
            // TOP BAR
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  TextButton(
                    onPressed: toggleLang,
                    child: Text(isEnglish ? "اردو" : "EN"),
                  ),
                ],
              ),
            ),

            // MAIN CONTENT
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Image.asset("assets/images/baby_cow.png", height: 120),

                    const SizedBox(height: 10),

                    Text(
                      isEnglish ? "Create Account" : "اکاؤنٹ بنائیں",
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 25),

                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // NAME
                          TextFormField(
                            controller: name,
                            decoration: input(isEnglish ? "Full Name" : "نام"),
                            validator: (v) => v == null || v.isEmpty ? "Required" : null,
                          ),
                          const SizedBox(height: 16),

                          // PHONE
                          TextFormField(
                            controller: phone,
                            keyboardType: TextInputType.phone,
                            decoration: input(
                              isEnglish ? "Phone Number" : "فون نمبر",
                              hint: "92312XXXXXXX",
                            ),
                            validator: (v) => v == null || v.isEmpty ? "Required" : null,
                          ),
                          const SizedBox(height: 16),

                          // EMAIL
                          TextFormField(
                            controller: email,
                            decoration: input(isEnglish ? "Email" : "ای میل"),
                            validator: (v) => v == null || v.isEmpty ? "Required" : null,
                          ),
                          const SizedBox(height: 16),

                          // PASSWORD
                          TextFormField(
                            controller: pass,
                            obscureText: !showPassword,
                            decoration: input(
                              isEnglish ? "Password" : "پاس ورڈ",
                              helper: isEnglish
                                  ? "Must contain A-Z, a-z, 0-9 & symbol"
                                  : "بڑا، چھوٹا، ہندسہ اور خاص نشان لازمی",
                            ).copyWith(
                              suffixIcon: IconButton(
                                icon: Icon(showPassword ? Icons.visibility : Icons.visibility_off),
                                onPressed: () => setState(() => showPassword = !showPassword),
                              ),
                            ),
                            validator: passwordValidate,
                          ),
                          const SizedBox(height: 16),

                          // ROLE DROPDOWN
                          DropdownButtonFormField(
                            initialValue: role,
                            decoration: input(isEnglish ? "Role" : "کردار"),
                            items: ["Owner", "Worker", "Vet", "Buyer"]
                                .map((r) => DropdownMenuItem(
                                      value: r,
                                      child: Text(isEnglish ? r : translateRole(r)),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              setState(() {
                                role = v!;
                                selectedCity = null;
                              });
                            },
                          ),
                          const SizedBox(height: 16),

                          // OWNER FIELDS
                          if (role == "Owner") ...[
                            TextFormField(
                              controller: dairyNameCtrl,
                              decoration: input(isEnglish ? "Dairy Name" : "ڈیری کا نام"),
                              validator: (v) => v == null || v.isEmpty ? "Required" : null,
                            ),
                            const SizedBox(height: 16),
                          ],

                          // WORKER FIELD
                          if (role == "Worker")
                            TextFormField(
                              controller: dairyCodeCtrl,
                              decoration: input(isEnglish ? "Enter Dairy Code" : "ڈیری کوڈ درج کریں"),
                              validator: (v) => v == null || v.isEmpty ? "Required" : null,
                            ),

                          const SizedBox(height: 16),

                          // CITY DROPDOWN (Owner + Vet only)
                          if (role == "Owner" || role == "Vet")
                            DropdownSearch<String>(
                              popupProps: const PopupProps.menu(
                                showSearchBox: true,
                                searchFieldProps: TextFieldProps(
                                  decoration: InputDecoration(hintText: "Search city..."),
                                ),
                              ),
                              items: pkCities,
                              selectedItem: selectedCity,
                              dropdownDecoratorProps: DropDownDecoratorProps(
                                dropdownSearchDecoration: input(isEnglish ? "City" : "شہر"),
                              ),
                              validator: (v) => v == null ? "Required" : null,
                              onChanged: (v) => selectedCity = v,
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    GradientButton(
                      text: isEnglish ? "Register" : "رجسٹر",
                      onPressed: _register,
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🔵 INPUT DECORATION
  InputDecoration input(String label, {String? hint, String? helper}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  // 🔵 PASSWORD VALIDATION
  String? passwordValidate(String? v) {
    final value = v ?? "";

    if (value.length < 8) return "Min 8 characters";
    if (!RegExp(r'[A-Z]').hasMatch(value)) return "At least 1 capital letter";
    if (!RegExp(r'[a-z]').hasMatch(value)) return "At least 1 small letter";
    if (!RegExp(r'\d').hasMatch(value)) return "At least 1 digit";
    if (!RegExp(r'[!@#\$%^&*(),.?\":{}|<>_\-]').hasMatch(value)) return "At least 1 special char";

    return null;
  }

  // 🔵 AUTH REGISTER
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: pass.text.trim(),
      );

      final user = cred.user!;
      await user.sendEmailVerification();

      _showVerifyPopup(user);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  void _showVerifyPopup(User user) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("Verify Email"),
        content: const Text("Verify email, then click continue."),
        actions: [
          TextButton(
            child: const Text("Continue"),
            onPressed: () async {
              await user.reload();
              if (!FirebaseAuth.instance.currentUser!.emailVerified) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text("Still not verified")));
                return;
              }

              await _saveUserToFirestore(user);

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => LoginScreen(isEnglish: isEnglish),
                ),
              );
            },
          )
        ],
      ),
    );
  }

  // ⭐⭐⭐ IMPORTANT — CREATE DAIRY DOCUMENT FOR OWNER ⭐⭐⭐
  Future<void> createDairyForOwner({
    required String ownerId,
    required String dairyName,
    required String city,
    required String phone,
  }) async {
    await FirebaseFirestore.instance.collection("dairies").doc(ownerId).set({
      "ownerId": ownerId,
      "name": dairyName,
      "city": city,
      "price": 0,
      "milkAvailable": 0,
      "phone": phone,
      "rating": 0.0,
      "totalRatings": 0,
      "timestamp": FieldValue.serverTimestamp(),
    });
  }

  // 🔵 SAVE USER + CREATE DAIRY (IF OWNER)
  Future<void> _saveUserToFirestore(User user) async {
    String dairyCodeToSave = "";
    String ownerIdToSave = "";

    if (role == "Owner") {
      dairyCodeToSave = generateDairyCode();
      ownerIdToSave = user.uid;
    } else if (role == "Worker") {
      dairyCodeToSave = dairyCodeCtrl.text.trim();

      final snap = await FirebaseFirestore.instance
          .collection("users")
          .where("dairyCode", isEqualTo: dairyCodeToSave)
          .where("role", isEqualTo: "Owner")
          .get();

      if (snap.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Invalid dairy code — no owner found")),
        );
        return;
      }

      ownerIdToSave = snap.docs.first.id;
    }

    // SAVE inside users collection
    await FirebaseFirestore.instance.collection("users").doc(user.uid).set({
      "uid": user.uid,
      "role": role,
      "email": user.email,
      "name": name.text.trim(),
      "phone": phone.text.trim(),
      "dairyName": dairyNameCtrl.text.trim(),
      "city": selectedCity ?? "",
      "dairyCode": dairyCodeToSave,
      "ownerId": ownerIdToSave,
      "createdAt": FieldValue.serverTimestamp(),
    });

    // ⭐ Create dairy for Owner (VERY IMPORTANT)
    if (role == "Owner") {
      await createDairyForOwner(
        ownerId: user.uid,
        dairyName: dairyNameCtrl.text.trim(),
        city: selectedCity ?? "",
        phone: phone.text.trim(),
      );
    }
  }

  String translateRole(String r) {
    switch (r) {
      case "Owner":
        return "مالک";
      case "Worker":
        return "ملازم";
      case "Vet":
        return "ویٹرنری";
      case "Buyer":
        return "خریدار";
      default:
        return r;
    }
  }
}
