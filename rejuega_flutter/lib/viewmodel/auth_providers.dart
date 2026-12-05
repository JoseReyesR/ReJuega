// (nuevo) Providers globales de autenticación y sesión.
import 'dart:async';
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

// (modificado) AuthRefreshNotifier con protección contra dispose
class AuthRefreshNotifier extends ChangeNotifier {
  late final StreamSubscription<User?> _subscription;
  bool _disposed = false;

  AuthRefreshNotifier(Stream<User?> authStateChanges) {
    _subscription = authStateChanges.listen((_) {
      // (nuevo) Solo notificar si NO está disposed
      if (!_disposed) {
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}

final authRefreshProvider = Provider<AuthRefreshNotifier>((ref) {
  final notifier = AuthRefreshNotifier(ref.watch(authServiceProvider).authStateChanges);
  ref.onDispose(notifier.dispose);
  return notifier;
});
