// (nuevo) Repositorio de usuarios para el panel de gestión.
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../util/logger.dart';
import '../../model/user_model.dart';
import '../remote/api/http_client.dart';

class UserRepository {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  Future<List<UserModel>> obtenerTodos() async {
    final snap = await _fs.collection('users').get();
    return snap.docs.map(UserModel.fromFirestore).toList();
  }

  Future<void> cambiarRol(String uid, String nuevoRol) async {
    try {
      await HttpClient.instance.put('/api/users/$uid/rol', data: {
        'rol': nuevoRol,
      });
      AppLogger.i('>>> USER ROL MySQL OK: $uid → $nuevoRol');
    } catch (e) {
      AppLogger.w('>>> USER ROL MySQL FAIL: $e');
    }
    await _fs.collection('users').doc(uid).update({'rol': nuevoRol});
    AppLogger.i('>>> USER ROL Firestore OK: $uid → $nuevoRol');
  }
}
