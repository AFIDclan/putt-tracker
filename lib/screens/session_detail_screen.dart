import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/session.dart';
import '../providers/session_provider.dart';

class SessionDetailScreen extends StatelessWidget {
  final Session session;

  const SessionDetailScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEEE, MMMM d, y').format(session.date);

    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat('MMM d, y').format(session.date)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            date,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Session photo
          if (session.photoPath != null &&
              File(session.photoPath!).existsSync())
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: GestureDetector(
                onTap: () => showDialog(
                  context: context,
                  builder: (ctx) => Dialog(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(File(session.photoPath!)),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(session.photoPath!),
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),

          // Summary card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _DetailStat(
                        label: 'Throws',
                        value: session.totalThrows.toString(),
                      ),
                      _DetailStat(
                        label: 'Makes',
                        value: session.totalMakes.toString(),
                      ),
                      _DetailStat(
                        label: 'Make %',
                        value:
                            '${session.makePercentage.toStringAsFixed(1)}%',
                      ),
                    ],
                  ),
                  if (session.basketName != null ||
                      session.windLevel != null) ...[
                    const Divider(height: 24),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (session.basketName != null)
                          Chip(
                            avatar: const Icon(Icons.sports_golf, size: 16),
                            label: Text(session.basketName!),
                          ),
                        if (session.windLevel != null)
                          Chip(
                            avatar: const Icon(Icons.air, size: 16),
                            label: Text('Wind ${session.windLevel}/10'),
                          ),
                      ],
                    ),
                  ],
                  if (session.notes != null &&
                      session.notes!.isNotEmpty) ...[
                    const Divider(height: 24),
                    Text(
                      session.notes!,
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          Text(
            'Batches (${session.batches.length})',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),

          ...session.batches.asMap().entries.map((entry) {
            final i = entry.key;
            final b = entry.value;
            final pct = b.makePercentage;
            final color = pct >= 70
                ? Colors.green
                : pct >= 50
                    ? Colors.orange
                    : Colors.red;

            return Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                title: Text('${b.makes} / ${b.throws} makes'),
                subtitle: Text(
                  '${b.distance.toStringAsFixed(0)} ft  •  '
                  '${pct.toStringAsFixed(0)}%',
                ),
                dense: true,
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Session'),
        content: const Text(
          'This session will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      await context.read<SessionProvider>().deleteSession(session.id!);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

class _DetailStat extends StatelessWidget {
  final String label;
  final String value;

  const _DetailStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
