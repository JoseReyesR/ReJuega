// (nuevo) Envoltorio de Firebase Auth + perfil Firestore + sync a Node.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../util/logger.dart';
import '../../../model/user_model.dart';
import '../api/http_client.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserModel> signIn({required String correo, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: correo.trim(),
      password: password,
    );
    final user = credential.user!;

    final profile = await loadOrCreateProfile(user);

    syncToNode(profile);

    return profile;
  }

  Future<UserModel> register({
    required String nombre,
    required String correo,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: correo.trim(),
      password: password,
    );
    final user = credential.user!;

    final profile = UserModel(
      uid: user.uid,
      nombre: nombre.trim(),
      correo: correo.trim(),
      rol: 'Donante',
    );

    await _firestore.collection('users').doc(user.uid).set({
      ...profile.toMap(),
      'fechaRegistro': _nowSql(),
    });

    syncToNode(profile);
    return profile;
  }

  Future<UserModel> loadOrCreateProfile(User user) async {
    final doc = await _firestore.collection('users').doc(user.uid).get();

    if (doc.exists) {
      return UserModel.fromFirestore(doc);
    }

    final profile = UserModel(
      uid: user.uid,
      nombre: user.displayName ?? user.email?.split('@').first ?? 'Usuario',
      correo: user.email ?? '',
      rol: 'Donante',
    );
    await _firestore.collection('users').doc(user.uid).set({
      ...profile.toMap(),
      'fechaRegistro': _nowSql(),
    });
    return profile;
  }

  Stream<UserModel?> profileStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  Future<void> actualizarPerfil(UserModel p) async {
    try {
      await HttpClient.instance.put('/api/users/${p.uid}', data: {
        'nombre': p.nombre,
        'telefono': p.telefono,
        'ciudad': p.ciudad,
        'direccion': p.direccion,
        'genero': p.genero,
      });
      AppLogger.i('>>> PROFILE UPDATE OK MySQL: ${p.uid}');
    } catch (e) {
      AppLogger.w('>>> PROFILE UPDATE FAIL MySQL: $e → solo Firestore');
    }

    try {
      await _firestore.collection('users').doc(p.uid).set({
        'nombre': p.nombre,
        'telefono': p.telefono,
        'ciudad': p.ciudad,
        'direccion': p.direccion,
        'genero': p.genero,
      }, SetOptions(merge: true));
      AppLogger.i('>>> PROFILE UPDATE OK Firestore: ${p.uid}');
    } catch (e) {
      AppLogger.e('>>> PROFILE UPDATE FAIL Firestore: ${p.uid} → $e');
      rethrow;
    }
  }

  void syncToNode(UserModel profile) {
    HttpClient.instance
        .post('/api/users/sync', data: {
      'firebase_uid': profile.uid,
      'nombre': profile.nombre,
      'correo': profile.correo,
      'rol': profile.rol,
    })
        .then((resp) {
      AppLogger.i('>>> USER SYNC OK: ${profile.uid} (HTTP ${resp.statusCode})');
    }).catchError((e) {
      AppLogger.w('>>> USER SYNC FAIL (server caído?): $e');
    });
  }

  Future<void> signOut() => _auth.signOut();

  String _nowSql() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${n.year}-${two(n.month)}-${two(n.day)} '
        '${two(n.hour)}:${two(n.minute)}:${two(n.second)}';
  }
}
