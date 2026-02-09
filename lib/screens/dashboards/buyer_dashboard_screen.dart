import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:smart_dairy_erp/screens/login_screen.dart';
import 'package:smart_dairy_erp/screens/buyer_dashboard_screens/dairy_detail_screen.dart';
import 'package:smart_dairy_erp/screens/buyer_dashboard_screens/buyer_profile_screen.dart';

class BuyerDashboardScreen extends StatefulWidget {
  final bool isEnglish;
  final ValueChanged<bool>? onLanguageToggle;

  const BuyerDashboardScreen({
    super.key,
    required this.isEnglish,
    this.onLanguageToggle,
  });

  @override
  State<BuyerDashboardScreen> createState() => _BuyerDashboardScreenState();
}

class _BuyerDashboardScreenState extends State<BuyerDashboardScreen> {
  late bool isEnglish;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String selectedCity = "Quetta";
  String searchCity = "";

  String? profilePhoto;

  final List<String> allCities = [
    "Abbottabad","Attock","Bahawalpur","Charsadda","Chiniot","Chitral",
    "Dera Ghazi Khan","Faisalabad","Gwadar","Gujranwala","Hub","Hyderabad",
    "Islamabad","Jacobabad","Jhelum","Karachi","Kasur","Khanewal","Kotli",
    "Lahore","Larkana","Mardan","Mingora","Mirpur","Mirpur Khas","Multan",
    "Muzaffargarh","Narowal","Nowshera","Okara","Peshawar","Quetta",
    "Rahim Yar Khan","Rawalpindi","Sahiwal","Sargodha","Sheikhupura",
    "Sialkot","Sukkur","Swat","Wah Cantt"
  ]..sort();

  @override
  void initState() {
    super.initState();
    isEnglish = widget.isEnglish;
    loadBuyerPhoto();
  }

  Future<void> loadBuyerPhoto() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    DocumentSnapshot snap =
        await FirebaseFirestore.instance.collection("users").doc(uid).get();

    setState(() {
      profilePhoto = snap["photoUrl"];
    });
  }

  void _toggleLanguage() {
    setState(() => isEnglish = !isEnglish);
    widget.onLanguageToggle?.call(isEnglish);
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isEnglish ? "Logout" : "لاگ آؤٹ"),
        content: Text(
          isEnglish ? "Do you want to logout?" : "کیا آپ لاگ آؤٹ کرنا چاہتے ہیں؟",
        ),
        actions: [
          TextButton(
            child: Text(isEnglish ? "Cancel" : "منسوخ"),
            onPressed: () => Navigator.pop(context),
          ),
          TextButton(
            child: Text(isEnglish ? "Logout" : "لاگ آؤٹ"),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => LoginScreen(isEnglish: isEnglish),
                ),
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------- RIGHT DRAWER ----------------
  Widget _cityDrawer() {
    List<String> filtered = allCities
        .where((c) => c.toLowerCase().contains(searchCity.toLowerCase()))
        .toList();

    return Drawer(
      width: 240,
      child: Padding(
        padding: const EdgeInsets.only(left: 18, right: 18, top: 80),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Select City",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              decoration: InputDecoration(
                hintText: "Search city...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey.shade200,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => searchCity = v),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (_, index) {
                  return ListTile(
                    dense: true,
                    title: Text(filtered[index]),
                    onTap: () {
                      setState(() => selectedCity = filtered[index]);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection("dairies")
        .where("city", isEqualTo: selectedCity);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF4F6FA),
      endDrawer: _cityDrawer(),

      // ---------------- HEADER ----------------
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        toolbarHeight: 70,

        // ✅ REMOVE ONLY THE 3 LINES ICON
        actions: const [
          SizedBox(width: 8), // keep right padding
        ],

        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // -------- PROFILE LEFT ----------
            GestureDetector(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BuyerProfileScreen(isEnglish: isEnglish),
                  ),
                );
                loadBuyerPhoto();
              },
              child: CircleAvatar(
                radius: 20,
                backgroundColor: Colors.grey.shade300,
                backgroundImage: profilePhoto != null
                    ? NetworkImage(profilePhoto!)
                    : const AssetImage("assets/images/default_user.png")
                        as ImageProvider,
              ),
            ),

            // ✅ BRING BACK URDU + EXIT
            Row(
              children: [
                GestureDetector(
                  onTap: _toggleLanguage,
                  child: Text(
                    isEnglish ? "اردو" : "EN",
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.red),
                  onPressed: _logout,
                ),
              ],
            ),
          ],
        ),
      ),

      // ---------------- BODY ----------------
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // -------- BIG TITLE --------
            Padding(
              padding: const EdgeInsets.only(left: 18, top: 8),
              child: Text(
                isEnglish ? "Buyer Dashboard" : "خریدار ڈیش بورڈ",
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  fontFamily: isEnglish ? null : "NotoNastaliq",
                ),
              ),
            ),

            const SizedBox(height: 20),

            // -------- CITY SELECT (FIXED OPEN DRAWER) --------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: GestureDetector(
                onTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 8)
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEnglish ? "Select City" : "شہر منتخب کریں",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        selectedCity,
                        style: const TextStyle(
                          fontSize: 17,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // -------- DAIRY LIST --------
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: query.snapshots(),
                builder: (_, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return Center(
                      child: Text(
                        isEnglish
                            ? "No dairies available in this city"
                            : "اس شہر میں کوئی ڈیری موجود نہیں",
                        style: const TextStyle(fontSize: 16),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    itemCount: snap.data!.docs.length,
                    itemBuilder: (_, i) {
                      final id = snap.data!.docs[i].id;
                      final d = snap.data!.docs[i].data()
                          as Map<String, dynamic>;
                      return _dairyCard(context, id, d);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- DAIRY CARD ----------------
  Widget _dairyCard(BuildContext context, String id, Map<String, dynamic> d) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFF1F5FF)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 12)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(d["name"] ?? "Dairy",
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              Text(d["city"] ?? "", style: const TextStyle(color: Colors.grey)),
            ],
          ),
          if ((d["address"] ?? "").toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(d["address"],
                  style: const TextStyle(color: Colors.black54)),
            ),
          if ((d["description"] ?? "").toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                d["description"],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54),
              ),
            ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(Icons.star, "${d["rating"] ?? 0}", Colors.amber),
              _chip(Icons.water_drop, "${d["milkAvailable"]} L", Colors.blue),
              _chip(Icons.currency_rupee, "Rs ${d["price"]}/L", Colors.green),
              _chip(Icons.phone, "${d["phone"]}", Colors.purple),
            ],
          ),

          const SizedBox(height: 14),

          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DairyDetailScreen(
                      isEnglish: isEnglish,
                      dairyId: id,
                      dairyData: d,
                    ),
                  ),
                );
              },
              child: Text(
                isEnglish ? "View Dairy" : "ڈیری دیکھیں",
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
