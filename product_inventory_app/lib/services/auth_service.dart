import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges {
    return _firebaseAuth.authStateChanges();
  }

  User? get currentUser {
    return _firebaseAuth.currentUser;
  }

  Future<void> login({required String email, required String password}) async {
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      switch (error.code) {
        case 'invalid-email':
          throw Exception('El correo electrónico no es válido.');

        case 'invalid-credential':
        case 'user-not-found':
        case 'wrong-password':
          throw Exception('El correo o la contraseña son incorrectos.');

        case 'user-disabled':
          throw Exception('La cuenta se encuentra deshabilitada.');

        case 'too-many-requests':
          throw Exception(
            'Se realizaron demasiados intentos. '
            'Intenta nuevamente más tarde.',
          );

        case 'network-request-failed':
          throw Exception('No fue posible conectarse con Firebase.');

        default:
          throw Exception('No fue posible iniciar sesión.');
      }
    }
  }

  Future<void> logout() async {
    await _firebaseAuth.signOut();
  }
}
