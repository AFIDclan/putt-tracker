import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../providers/session_provider.dart';
import '../providers/basket_provider.dart';

class SaveSessionSheet extends StatefulWidget {
  const SaveSessionSheet({super.key});

  @override
  State<SaveSessionSheet> createState() => _SaveSessionSheetState();
}

class _SaveSessionSheetState extends State<SaveSessionSheet> {
  int? _basketId;
  String? _basketName;
  int _windLevel = 0;
  final _notesController = TextEditingController();
  bool _saving = false;
  String? _photoPath;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    final docsDir = await getApplicationDocumentsDirectory();
    final destDir = Directory(p.join(docsDir.path, 'session_photos'));
    await destDir.create(recursive: true);
    final dest = p.join(
        destDir.path, 'session_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await File(picked.path).copy(dest);
    if (!mounted) return;
    setState(() => _photoPath = dest);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await context.read<SessionProvider>().saveSession(
          basketId: _basketId,
          basketName: _basketName,
          windLevel: _windLevel,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          photoPath: _photoPath,
        );
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final baskets = context.watch<BasketProvider>().baskets;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final totalThrows = context.read<SessionProvider>().totalThrows;
    final totalMakes = context.read<SessionProvider>().totalMakes;
    final pct = context.read<SessionProvider>().makePercentage;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              const Text(
                'Save Session',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),

          // Session summary
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 12,
                horizontal: 16,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _SummaryStat(
                    label: 'Throws',
                    value: totalThrows.toString(),
                  ),
                  _SummaryStat(
                    label: 'Makes',
                    value: totalMakes.toString(),
                  ),
                  _SummaryStat(
                    label: 'Make %',
                    value: '${pct.toStringAsFixed(1)}%',
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Basket picker
          DropdownButtonFormField<int>(
            initialValue: _basketId,
            decoration: const InputDecoration(
              labelText: 'Basket (optional)',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('None')),
              ...baskets.map(
                (b) => DropdownMenuItem(value: b.id, child: Text(b.name)),
              ),
            ],
            onChanged: (v) => setState(() {
              _basketId = v;
              _basketName = v == null
                  ? null
                  : baskets.firstWhere((b) => b.id == v).name;
            }),
          ),

          const SizedBox(height: 16),

          // Wind level
          Row(
            children: [
              const Text(
                'Wind Level: ',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              Text(
                '$_windLevel',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const Text(' / 10'),
            ],
          ),
          Slider(
            value: _windLevel.toDouble(),
            min: 0,
            max: 10,
            divisions: 10,
            label: _windLevel.toString(),
            onChanged: (v) => setState(() => _windLevel = v.round()),
          ),

          // Notes
          TextField(
            controller: _notesController,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),

          const SizedBox(height: 16),

          // Photo
          Row(
            children: [
              Expanded(
                child: _photoPath != null
                    ? Stack(
                        alignment: Alignment.topRight,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(_photoPath!),
                              height: 100,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.cancel,
                                color: Colors.white),
                            onPressed: () =>
                                setState(() => _photoPath = null),
                          ),
                        ],
                      )
                    : OutlinedButton.icon(
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: const Text('Add Photo (optional)'),
                        onPressed: () => showModalBottomSheet(
                          context: context,
                          builder: (ctx) => SafeArea(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.camera_alt),
                                  title: const Text('Take photo'),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _pickPhoto(ImageSource.camera);
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.photo_library),
                                  title: const Text('Choose from gallery'),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _pickPhoto(ImageSource.gallery);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'SAVE SESSION',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}
