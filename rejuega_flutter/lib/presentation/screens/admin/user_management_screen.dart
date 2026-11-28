// (nuevo) Lista de usuarios con selector de rol (solo Admin).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/user_model.dart';
import '../../../state/auth_providers.dart';
import '../../../state/data_providers.dart';

class UserManagementScreen extends ConsumerWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adminUid = ref.watch(currentUserProvider).value?.uid ?? '';
    final listaAsync = ref.watch(allUsersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Gestión de Usuarios')),
      body: listaAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (lista) {
          final ordenada = [...lista]..sort((a, b) {
              final orden = {'Administrador': 0, 'Gestor': 1, 'Donante': 2};
              return (orden[a.rol] ?? 9).compareTo(orden[b.rol] ?? 9);
            });
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(allUsersProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: ordenada.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) {
                final u = ordenada[i];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text(u.nombre.isNotEmpty ? u.nombre[0].toUpperCase() : '?')),
                    title: Text(u.nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(u.correo),
                    trailing: SizedBox(
                      width: 150,
                      child: DropdownButton<String>(
                        value: u.rol,
                        isExpanded: true,
                        underline: const SizedBox(),
                        items: const ['Donante', 'Gestor', 'Administrador']
                            .map((r) => DropdownMenuItem(
                                  value: r,
                                  child: Text(r,
                                      style: TextStyle(
                                          color: AppColors.colorForRol(r),
                                          fontWeight: FontWeight.w600)),
                                ))
                            .toList(),
                        onChanged: u.uid == adminUid
                            ? null  // (nuevo) No se puede cambiar su propio rol.
                            : (nuevo) async {
                                try {
                                  await ref.read(userRepositoryProvider).cambiarRol(u.uid, nuevo!);
                                  ref.invalidate(allUsersProvider);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('${u.nombre} ahora es $nuevo')),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Error: $e')));
                                  }
                                }
                              },
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
