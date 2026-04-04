import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/session_provider.dart';
import 'save_session_sheet.dart';

class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key});

  static const List<double> _distances = [
    10,
    15,
    20,
    25,
    30,
    35,
    40,
    45,
    50,
    60,
  ];

  Future<void> _handleBack(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard Session?'),
        content: const Text('Your current session data will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;
    context.read<SessionProvider>().cancelSession();
    Navigator.of(context).pop();
  }

  void _deleteActiveBatch(BuildContext context, int index) {
    context.read<SessionProvider>().removeActiveBatchAt(index);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Batch deleted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SessionProvider>(
      builder: (context, sp, _) {
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            await _handleBack(context);
          },
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Live Session'),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => _handleBack(context),
              ),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _LabeledControl(
                            label: 'Distance',
                            child: DropdownButtonFormField<double>(
                              initialValue: sp.currentDistance,
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              items: _distances
                                  .map(
                                    (distance) => DropdownMenuItem<double>(
                                      value: distance,
                                      child: Text(
                                        '${distance.toStringAsFixed(0)} ft',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  sp.setDistance(value);
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _LabeledControl(
                            label: 'Batch Size',
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outline,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  IconButton(
                                    onPressed: sp.batchSize > 1
                                        ? () => sp.setBatchSize(
                                              sp.batchSize - 1,
                                            )
                                        : null,
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                  Text(
                                    '${sp.batchSize}',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: sp.batchSize < 30
                                        ? () => sp.setBatchSize(
                                              sp.batchSize + 1,
                                            )
                                        : null,
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 20,
                          horizontal: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _BigStat(
                              label: 'Throws',
                              value: sp.totalThrows.toString(),
                            ),
                            _BigStat(
                              label: 'Makes',
                              value: sp.totalMakes.toString(),
                            ),
                            _BigStat(
                              label: 'Make %',
                              value:
                                  '${sp.makePercentage.toStringAsFixed(1)}%',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'CURRENT BATCH',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          iconSize: 44,
                          onPressed: sp.decrementMake,
                          icon: const Icon(Icons.remove_circle),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          children: [
                            Text(
                              '${sp.currentBatchMakes}',
                              style: const TextStyle(
                                fontSize: 56,
                                fontWeight: FontWeight.bold,
                                height: 1.0,
                              ),
                            ),
                            Text(
                              'of ${sp.batchSize} makes',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          iconSize: 44,
                          onPressed: sp.currentBatchMakes < sp.batchSize
                              ? sp.incrementMake
                              : null,
                          icon: const Icon(Icons.add_circle),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: sp.logBatch,
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(
                        'Log Batch (${sp.batchSize} throws, '
                        '${sp.currentBatchMakes} makes)',
                      ),
                    ),
                    if (sp.activeBatches.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        'LOGGED BATCHES',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...sp.activeBatches.reversed
                          .toList()
                          .asMap()
                          .entries
                          .map((entry) {
                        final displayIndex = entry.key;
                        final batch = entry.value;
                        final batchIndex =
                            sp.activeBatches.length - 1 - displayIndex;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Text('${batchIndex + 1}'),
                            ),
                            title: Text('${batch.makes}/${batch.throws} makes'),
                            subtitle: Text(
                              '${batch.distance.toStringAsFixed(0)} ft  •  '
                              '${batch.makePercentage.toStringAsFixed(0)}%',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              tooltip: 'Delete batch',
                              onPressed: () =>
                                  _deleteActiveBatch(context, batchIndex),
                            ),
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: sp.activeBatches.isEmpty
                          ? null
                          : () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                builder: (_) => const SaveSessionSheet(),
                              ),
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            Theme.of(context).colorScheme.tertiary,
                        foregroundColor:
                            Theme.of(context).colorScheme.onTertiary,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                      ),
                      child: const Text(
                        'FINISH SESSION',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LabeledControl extends StatelessWidget {
  final String label;
  final Widget child;

  const _LabeledControl({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _BigStat extends StatelessWidget {
  final String label;
  final String value;

  const _BigStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
      ],
    );
  }
}
