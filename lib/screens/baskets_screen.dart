import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import '../models/basket.dart';
import '../providers/basket_provider.dart';

class BasketsScreen extends StatelessWidget {
  const BasketsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Baskets')),
      body: Consumer<BasketProvider>(
        builder: (context, bp, _) {
          if (bp.baskets.isEmpty) {
            return const Center(
              child: Text(
                'No baskets yet.\nTap + to add one.',
                textAlign: TextAlign.center,
              ),
            );
          }
          return ListView.separated(
            itemCount: bp.baskets.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              // hint shown once above the list
              final basket = bp.baskets[i];
              return ListTile(
                leading: _BasketAvatar(basket: basket),
                title: Text(basket.name),
                subtitle: const Text(
                  'Tap photo to view  •  Long-press to change',
                  style: TextStyle(fontSize: 11),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(context, basket),
                ),
                onTap: () => _viewPhoto(context, basket),
                onLongPress: () => _showPhotoOptions(context, basket),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _viewPhoto(BuildContext context, Basket basket) {
    if (basket.imagePath == null || !File(basket.imagePath!).existsSync()) {
      // No photo yet — open edit sheet instead
      _showPhotoOptions(context, basket);
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(File(basket.imagePath!)),
        ),
      ),
    );
  }

  Future<void> _showPhotoOptions(BuildContext context, Basket basket) async {
    final bp = context.read<BasketProvider>();
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take photo'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            if (basket.imagePath != null) ...[  
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Remove photo',
                    style: TextStyle(color: Colors.red)),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
            ]
          ],
        ),
      ),
    );

    if (choice == null || !context.mounted) return;

    if (choice == 'remove') {
      final imagePath = basket.imagePath;
      if (imagePath != null) {
        final f = File(imagePath);
        if (await f.exists()) await f.delete();
      }
      if (!context.mounted) return;
      await bp.updateBasketImage(basket.id!, null);
      return;
    }

    final source =
        choice == 'camera' ? ImageSource.camera : ImageSource.gallery;
    final picked = await ImagePicker().pickImage(source: source, imageQuality: 85);
    if (picked == null || !context.mounted) return;

    final docsDir = await getApplicationDocumentsDirectory();
    final destDir = Directory(p.join(docsDir.path, 'basket_images'));
    await destDir.create(recursive: true);
    final dest = p.join(destDir.path, 'basket_${basket.id}_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await File(picked.path).copy(dest);

    if (!context.mounted) return;
    await bp.updateBasketImage(basket.id!, dest);
  }

  Future<void> _confirmDelete(BuildContext context, Basket basket) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Basket'),
        content: Text('Delete "${basket.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      if (basket.imagePath != null) {
        final f = File(basket.imagePath!);
        if (await f.exists()) await f.delete();
      }
      if (!context.mounted) return;
      await context.read<BasketProvider>().deleteBasket(basket.id!);
    }
  }

  void _showAddDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Basket'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Basket name',
            border: OutlineInputBorder(),
          ),
          textCapitalization: TextCapitalization.words,
          onSubmitted: (_) {
            if (controller.text.trim().isNotEmpty) {
              context.read<BasketProvider>().addBasket(controller.text.trim());
              Navigator.pop(ctx);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                context
                    .read<BasketProvider>()
                    .addBasket(controller.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _BasketAvatar extends StatelessWidget {
  final Basket basket;
  const _BasketAvatar({required this.basket});

  @override
  Widget build(BuildContext context) {
    if (basket.imagePath != null) {
      final file = File(basket.imagePath!);
      if (file.existsSync()) {
        return CircleAvatar(
          radius: 24,
          backgroundImage: FileImage(file),
        );
      }
    }
    return CircleAvatar(
      radius: 24,
      backgroundColor:
          Theme.of(context).colorScheme.primaryContainer,
      child: const Icon(Icons.sports_golf, size: 20),
    );
  }
}
