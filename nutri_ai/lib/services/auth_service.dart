import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  static final _auth = FirebaseAuth.instance;

  // Register and return uid
  static Future<String> registerWithEmail(String email, String password) async {
    final userCred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = userCred.user?.uid;
    if (uid == null) throw Exception('Failed to create user');
    return uid;
  }

  // Sign-in and return uid
  static Future<String> signIn(String email, String password) async {
    final userCred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = userCred.user?.uid;
    if (uid == null) throw Exception('Login failed');
    return uid;
  }

  static Future<void> signOut() async {
    await _auth.signOut();
  }

  static String? currentUid() => _auth.currentUser?.uid;
}
