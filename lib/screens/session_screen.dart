import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/session_provider.dart';
import 'save_session_sheet.dart';

class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key});

  static const List<double> _distances = [
    10, 15, 20, 25, 30, 35, 40, 45, 50, 60,
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final sp = context.read<SessionProvider>();
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Discard Session?'),
            content: const Text(
              'Your current session data will be lost.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Keep'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'Discard',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        );
        if (confirm == true && context.mounted) {
          sp.cancelSession();
          Navigator.of(context).pop();
        }
      },
      child: Consumer<SessionProvider>(
        builder: (context, sp, _) {
          return Scaffold(
            appBar: AppBar(title: const Text('New Session')),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Distance + Batch Size ──────────────────────────────
                  Row(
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
                                  (d) => DropdownMenuItem(
                                    value: d,
                                    child: Text(
                                      '${d.toStringAsFixed(0)} ft',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) => sp.setDistance(v!),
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
                              borderRadius: BorderRadius.circular(4),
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
                                  padding: EdgeInsets.zero,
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
                                  padding: EdgeInsets.zero,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Running Totals ─────────────────────────────────────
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
                  const Divider(),

                  // ── Current Batch ──────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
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
                  ),

                  // Makes counter
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        iconSize: 44,
                        onPressed: sp.currentBatchMakes > 0
                            ? sp.decrementMake
                            : null,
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
                      'Log Batch  (${sp.batchSize} throws, '
                      '${sp.currentBatchMakes} makes)',
                    ),
                  ),

                  // ── Batch log preview ──────────────────────────────────
                  if (sp.activeBatches.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '${sp.activeBatches.length} batch'
                        '${sp.activeBatches.length == 1 ? '' : 'es'} logged',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                    ),
                    ...sp.activeBatches.reversed.take(4).map(
                          (b) => Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 6,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${b.makes}/${b.throws} '
                                  '@ ${b.distance.toStringAsFixed(0)} ft  •  '
                                  '${b.makePercentage.toStringAsFixed(0)}%',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ),
                    if (sp.activeBatches.length > 4)
                      Text(
                        '…and ${sp.activeBatches.length - 4} more',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                  ],

                  const SizedBox(height: 32),

                  // ── Finish Session ─────────────────────────────────────
                  FilledButton(
                    onPressed: sp.activeBatches.isEmpty
                        ? null
                        : () => showModalBottomSheet(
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
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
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
            color:
                Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
      ],
    );
  }
}
