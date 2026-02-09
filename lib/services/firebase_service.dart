import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // =========================================================
  // REGISTER — EMAIL ONLY (BUYER / OWNER / VET / WORKER)
  // =========================================================
  Future<UserCredential?> register(String email, String pass) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: pass,
      );

      await cred.user!.sendEmailVerification();
      return cred;
    } catch (e) {
      return null;
    }
  }

  // =========================================================
  // SAVE USER DATA
  // =========================================================
  Future<void> saveUserData({
    required String uid,
    required String email,
    required String role,
    required String city,
  }) async {
    await _firestore.collection("users").doc(uid).set({
      "email": email,
      "role": role, // Buyer / Owner / Vet / Worker
      "city": city,
      "active": true, // 🔑 IMPORTANT
      "createdAt": FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // LOGIN — NORMAL USERS
  // =========================================================
  Future<String?> login(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // EMAIL VERIFIED CHECK
      if (!cred.user!.emailVerified) {
        await _auth.signOut();
        return "NOT_VERIFIED";
      }

      // LOAD USER DOCUMENT
      final doc = await _firestore
          .collection("users")
          .doc(cred.user!.uid)
          .get();

      if (!doc.exists) {
        await _auth.signOut();
        return null;
      }

      // 🔒 ACTIVE CHECK
      if (doc.data()?['active'] == false) {
        await _auth.signOut();
        return "BLOCKED";
      }

      return doc["role"]; // Buyer / Owner / Vet / Worker
    } catch (e) {
      return null;
    }
  }

  // =========================================================
  // ADMIN LOGIN (WEB ONLY)
  // =========================================================
  Future<bool> adminLogin(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final adminDoc = await _firestore
          .collection("admins")
          .doc(cred.user!.uid)
          .get();

      if (!adminDoc.exists) {
        await _auth.signOut();
        return false;
      }

      if (adminDoc.data()?['active'] == false) {
        await _auth.signOut();
        return false;
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  // =========================================================
  // PASSWORD RESET
  // =========================================================
  Future<void> sendReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // =========================================================
  // LOGOUT
  // =========================================================
  Future<void> logout() async {
    await _auth.signOut();
  }
}
