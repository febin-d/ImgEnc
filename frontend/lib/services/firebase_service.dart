import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential> signInWithEmailAndPassword(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> createUserWithEmailAndPassword(String email, String password, String username) async {
    UserCredential credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    if (credential.user != null) {
      // Set display name in auth
      await credential.user!.updateDisplayName(username);
      // Store additional info in firestore
      await _firestore.collection('users').doc(credential.user!.uid).set({
        'username': username,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return credential;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> addHistoryRecord(String operation, String description, bool success) async {
    if (currentUser == null) return;
    try {
      await _firestore.collection('users').doc(currentUser!.uid).collection('history').add({
        'operation': operation, // e.g. "Encode", "Decode"
        'description': description, // e.g. "Hidden message 'Hello'", "Secret file 'doc.pdf'"
        'success': success,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Failed to add history: $e");
    }
  }

  Stream<QuerySnapshot> getHistory() {
    if (currentUser == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .collection('history')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }
}
