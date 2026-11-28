// (nuevo) Repositorio de usuarios para el panel de gestión.
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/logger.dart';
import '../models/user_model.dart';
import '../services/http_client.dart';

class UserRepository {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  // (nuevo) Listar todos los usuarios (desde Firestore, que es la fuente autoritativa de roles).
  Future<List<UserModel>> obtenerTodos() async {
    final snap = await _fs.collection('users').get();
    return snap.docs.map(UserModel.fromFirestore).toList();
  }

  // (nuevo) Cambiar rol (solo Admin).
  Future<void> cambiarRol(String uid, String nuevoRol) async {
    // (nuevo) MySQL vía Node.
    try {
      await HttpClient.instance.put('/api/users/$uid/rol', data: {
        'rol': nuevoRol,
      });
      AppLogger.i('>>> USER ROL MySQL OK: $uid → $nuevoRol');
    } catch (e) {
      AppLogger.w('>>> USER ROL MySQL FAIL: $e');
    }
    // (nuevo) Firestore siempre.
    await _fs.collection('users').doc(uid).update({'rol': nuevoRol});
    AppLogger.i('>>> USER ROL Firestore OK: $uid → $nuevoRol');
  }
}
