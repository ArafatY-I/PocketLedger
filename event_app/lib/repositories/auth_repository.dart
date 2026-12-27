import 'package:firebase_auth/firebase_auth.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(mapAuthError(e));
    }
  }

  Future<UserCredential> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final trimmedName = displayName.trim();
      if (trimmedName.isNotEmpty) {
        await credential.user?.updateDisplayName(trimmedName);
      }
      return credential;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(mapAuthError(e));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(mapAuthError(e));
    }
  }

  Future<void> updateDisplayName(String displayName) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure('You must be signed in to update your profile.');
    }
    try {
      await user.updateDisplayName(displayName.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(mapAuthError(e));
    }
  }

  /// Prepared architecture for Google Sign-In.
  ///
  /// Intentionally disabled until Google Sign-In provider is enabled in
  /// Firebase Console (`Authentication > Sign-in method > Google`), SHA-1
  /// fingerprints are added for Android, and `localhost` is authorized for Web.
  Future<UserCredential> signInWithGoogle() async {
    throw const AuthFailure(
      'Google Sign-In is not enabled yet for this Firebase project. '
      'Enable Google in Firebase Console Authentication settings and add '
      'Android SHA-1 / Web authorized domain to activate it.',
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> reauthenticateAndDelete({required String password}) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw const AuthFailure('No signed-in account found.');
    }
    try {
      final cred = EmailAuthProvider.credential(email: email, password: password);
      await user.reauthenticateWithCredential(cred);
      await user.delete();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(mapAuthError(e));
    }
  }

  Future<void> deleteCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(mapAuthError(e));
    }
  }

  static String mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'weak-password':
        return 'Please choose a stronger password (at least 6 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection and try again.';
      case 'requires-recent-login':
        return 'Please re-enter your password to confirm this sensitive action.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in Firebase Authentication yet.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
