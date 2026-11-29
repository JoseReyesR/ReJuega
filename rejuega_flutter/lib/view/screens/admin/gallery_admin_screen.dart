// (nuevo) Galería de evidencias con subida a Cloudinary.
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../../model/app_models.dart';
import '../../../data/remote/api/cloudinary_service.dart';
import '../../../viewmodel/auth_providers.dart';
import '../../../viewmodel/campaign_providers.dart';
import '../../../viewmodel/data_providers.dart';

class GalleryAdminScreen extends ConsumerStatefulWidget {
  const GalleryAdminScreen({super.key});
  @override
  ConsumerState<GalleryAdminScreen> createState() => _GalleryAdminScreenState();
}

class _GalleryAdminScreenState extends ConsumerState<GalleryAdminScreen> {
  String? _campaignId;

  @override
  Widget build(BuildContext context) {
    final campanasAsync = ref.watch(campaignsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Galería de Evidencias')),
      body: campanasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (resultado) {
          final lista = resultado.data;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  value: _campaignId,
                  decoration: const InputDecoration(labelText: 'Selecciona campaña'),
                  items: lista
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.titulo)))
                      .toList(),
                  onChanged: (v) => setState(() => _campaignId = v),
                ),
              ),
              if (_campaignId != null)
                Expanded(child: _GaleriaContent(campaignId: _campaignId!)),
            ],
          );
        },
      ),
    );
  }
}

class _GaleriaContent extends ConsumerWidget {
  final String campaignId;
  const _GaleriaContent({required this.campaignId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final galeriaAsync = ref.watch(galleryByCampaignProvider(campaignId));

    return galeriaAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (lista) {
        return Stack(
          children: [
            if (lista.isEmpty)
              const Center(child: Text('Aún no hay evidencias.'))
            else
              GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8),
                itemCount: lista.length,
                itemBuilder: (ctx, i) {
                  final ev = lista[i];
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(imageUrl: ev.fotoUrl, fit: BoxFit.cover),
                      ),
                      Positioned(
                        top: 4, right: 4,
                        child: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                          onPressed: () async {
                            await ref.read(galleryRepositoryProvider).eliminarEvidencia(ev.id);
                            ref.invalidate(galleryByCampaignProvider);
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            Positioned(
              right: 16, bottom: 16,
              child: FloatingActionButton.extended(
                onPressed: () => _subir(context, ref),
                icon: const Icon(Icons.add_photo_alternate),
                label: const Text('Subir'),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _subir(BuildContext context, WidgetRef ref) async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (x == null) return;

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Subiendo imagen...')),
    );

    try {
      final url = await CloudinaryService.subirImagen(File(x.path));
      final uid = ref.read(currentUserProvider).value?.uid ?? '';
      final ev = EvidenciaModel(
        id: const Uuid().v4(),
        campaignId: campaignId,
        fotoUrl: url,
        descripcion: 'Evidencia subida',
        subidoPor: uid,
        fechaSubida: DateTime.now().millisecondsSinceEpoch,
      );
      await ref.read(galleryRepositoryProvider).subirEvidencia(ev);
      ref.invalidate(galleryByCampaignProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }
}
