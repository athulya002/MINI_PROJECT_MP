import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String testCollection = 'test_data';

  // --- Authentication Methods ---

  // 1. Registration
  Future<User?> registerWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } on FirebaseAuthException catch (e) {
      print('Registration Error: ${e.message}');
      return null;
    }
  }

  // 2. Login
  Future<User?> signInWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } on FirebaseAuthException catch (e) {
      print('Login Error: ${e.message}');
      return null;
    }
  }

  // 3. Logout
  Future<void> signOut() async {
    await _auth.signOut();
  }


  // --- Firestore CRUD Methods ---

  // 4. Data Upload (Create)
  Future<void> addTestData(String data) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection(testCollection).add({
        'uid': user.uid,
        'data': data,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }


Stream<QuerySnapshot> getTestData() {
  return _firestore.collection(testCollection)
      .where('uid', isEqualTo: _auth.currentUser?.uid) 
      .orderBy('timestamp', descending: true)
      .snapshots();
}
}

