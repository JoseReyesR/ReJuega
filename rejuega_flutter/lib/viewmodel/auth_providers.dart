// (nuevo) Providers globales de autenticación y sesión.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../model/user_model.dart';
import '../data/remote/firebase/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

final currentUserProvider = StreamProvider<UserModel?>((ref) {
  final auth = ref.watch(authStateProvider);

  if (auth.isLoading) return Stream.value(null);
  final user = auth.value;
  if (user == null) return Stream.value(null);

  return ref.watch(authServiceProvider).profileStream(user.uid);
});

class AuthRefreshNotifier extends ChangeNotifier {
  AuthRefreshNotifier(AuthService service) {
    service.authStateChanges.listen((_) => notifyListeners());
  }
}

final authRefreshProvider = Provider<AuthRefreshNotifier>((ref) {
  final notifier = AuthRefreshNotifier(ref.watch(authServiceProvider));
  ref.onDispose(notifier.dispose);
  return notifier;
});
