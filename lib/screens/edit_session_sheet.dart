import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../models/session.dart';
import '../providers/basket_provider.dart';
import '../providers/session_provider.dart';

class EditSessionSheet extends StatefulWidget {
  final Session session;

  const EditSessionSheet({super.key, required this.session});

  @override
  State<EditSessionSheet> createState() => _EditSessionSheetState();
}

class _EditSessionSheetState extends State<EditSessionSheet> {
  late int? _basketId;
  late String? _basketName;
  late int _windLevel;
  late final TextEditingController _notesController;
  late String? _photoPath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _basketId = widget.session.basketId;
    _basketName = widget.session.basketName;
    _windLevel = widget.session.windLevel ?? 0;
    _notesController = TextEditingController(text: widget.session.notes ?? '');
    _photoPath = widget.session.photoPath;
  }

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
      destDir.path,
      'session_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await File(picked.path).copy(dest);
    if (!mounted) return;
    setState(() => _photoPath = dest);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final notes = _notesController.text.trim();
    final updated = Session(
      id: widget.session.id,
      date: widget.session.date,
      basketId: _basketId,
      basketName: _basketName,
      windLevel: _windLevel,
      notes: notes.isEmpty ? null : notes,
      isComplete: widget.session.isComplete,
      batches: widget.session.batches,
      photoPath: _photoPath,
    );
    await context.read<SessionProvider>().updateSavedSession(updated);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final baskets = context.watch<BasketProvider>().baskets;
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(
                  'Edit Session',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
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
                    _EditSummaryStat(
                      label: 'Throws',
                      value: widget.session.totalThrows.toString(),
                    ),
                    _EditSummaryStat(
                      label: 'Makes',
                      value: widget.session.totalMakes.toString(),
                    ),
                    _EditSummaryStat(
                      label: 'Make %',
                      value:
                          '${widget.session.makePercentage.toStringAsFixed(1)}%',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _basketId,
              decoration: const InputDecoration(
                labelText: 'Basket (optional)',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('None')),
                ...baskets.map(
                  (basket) => DropdownMenuItem(
                    value: basket.id,
                    child: Text(basket.name),
                  ),
                ),
              ],
              onChanged: (value) => setState(() {
                _basketId = value;
                _basketName = value == null
                    ? null
                    : baskets.firstWhere((basket) => basket.id == value).name;
              }),
            ),
            const SizedBox(height: 16),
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
              onChanged: (value) => setState(() => _windLevel = value.round()),
            ),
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
            if (_photoPath != null) ...[
              Stack(
                alignment: Alignment.topRight,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(_photoPath!),
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.cancel, color: Colors.white),
                    onPressed: () => setState(() => _photoPath = null),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              icon: Icon(_photoPath == null
                  ? Icons.add_a_photo_outlined
                  : Icons.photo_camera_back_outlined),
              label: Text(_photoPath == null ? 'Add Photo' : 'Change Photo'),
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
                      'SAVE CHANGES',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditSummaryStat extends StatelessWidget {
  final String label;
  final String value;

  const _EditSummaryStat({required this.label, required this.value});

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