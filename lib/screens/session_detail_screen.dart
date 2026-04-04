import 'dart:io';
import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/session.dart';
import '../models/batch.dart';
import '../providers/session_provider.dart';
import 'edit_session_sheet.dart';

class SessionDetailScreen extends StatelessWidget {
  final Session session;

  const SessionDetailScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final currentSession = context.watch<SessionProvider>().getSessionById(
          session.id!,
        ) ??
        session;
    final date = DateFormat('EEEE, MMMM d, y').format(currentSession.date);

    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat('MMM d, y').format(currentSession.date)),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => EditSessionSheet(session: currentSession),
            ),
          ),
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
          if (currentSession.photoPath != null &&
              File(currentSession.photoPath!).existsSync())
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: GestureDetector(
                onTap: () => showDialog(
                  context: context,
                  builder: (ctx) => Dialog(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(File(currentSession.photoPath!)),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(currentSession.photoPath!),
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
                        value: currentSession.totalThrows.toString(),
                      ),
                      _DetailStat(
                        label: 'Makes',
                        value: currentSession.totalMakes.toString(),
                      ),
                      _DetailStat(
                        label: 'Make %',
                        value: '${currentSession.makePercentage.toStringAsFixed(1)}%',
                      ),
                    ],
                  ),
                  if (currentSession.basketName != null ||
                      currentSession.windLevel != null) ...[
                    const Divider(height: 24),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (currentSession.basketName != null)
                          Chip(
                            avatar: const Icon(Icons.sports_golf, size: 16),
                            label: Text(currentSession.basketName!),
                          ),
                        if (currentSession.windLevel != null)
                          Chip(
                            avatar: const Icon(Icons.air, size: 16),
                            label: Text('Wind ${currentSession.windLevel}/10'),
                          ),
                      ],
                    ),
                  ],
                  if (currentSession.notes != null &&
                      currentSession.notes!.isNotEmpty) ...[
                    const Divider(height: 24),
                    Text(
                      currentSession.notes!,
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Batch make% chart
          if (currentSession.batches.length >= 2)
            _BatchChart(batches: currentSession.batches),

          const SizedBox(height: 16),
          Text(
            'Batches (${currentSession.batches.length})',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),

          ...currentSession.batches.asMap().entries.map((entry) {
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
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Delete batch',
                  onPressed: () => _confirmBatchDelete(
                    context,
                    sessionId: currentSession.id!,
                    batch: b,
                  ),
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

  Future<void> _confirmBatchDelete(
    BuildContext context, {
    required int sessionId,
    required Batch batch,
  }) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Batch'),
        content: Text(
          'Delete ${batch.makes}/${batch.throws} '
          '@ ${batch.distance.toStringAsFixed(0)} ft?',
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
    if (confirm != true || !context.mounted) return;
    final stillExists =
        await context.read<SessionProvider>().deleteSavedBatch(
              sessionId: sessionId,
              batchId: batch.id!,
            );
    if (!context.mounted) return;
    if (stillExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Batch deleted')),
      );
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Last batch deleted, session removed')),
    );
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

/// Line chart: one coloured line per distance, plus a grey boxcar average line.
class _BatchChart extends StatelessWidget {
  final List<Batch> batches;
  const _BatchChart({required this.batches});

  static const int _boxcar = 3; // rolling window size

  // Distinct distances in the order they first appear
  List<double> get _distances {
    final seen = <double>{};
    return batches
        .map((b) => b.distance)
        .where((d) => seen.add(d))
        .toList();
  }

  static const List<Color> _palette = [
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.red,
    Colors.indigo,
  ];

  @override
  Widget build(BuildContext context) {
    final distances = _distances;

    // Build one LineChartBarData per distance
    final lineBars = <LineChartBarData>[];
    for (var di = 0; di < distances.length; di++) {
      final dist = distances[di];
      final pts = <FlSpot>[];
      for (var i = 0; i < batches.length; i++) {
        if (batches[i].distance == dist) {
          pts.add(FlSpot(i.toDouble(), batches[i].makePercentage));
        }
      }
      lineBars.add(LineChartBarData(
        spots: pts,
        color: _palette[di % _palette.length],
        barWidth: 2,
        dotData: FlDotData(show: pts.length <= 12),
        isCurved: false,
      ));
    }

    // Boxcar (rolling) average across ALL batches
    final allPcts = batches.map((b) => b.makePercentage).toList();
    final boxcarSpots = <FlSpot>[];
    for (var i = 0; i < allPcts.length; i++) {
      final start = max(0, i - _boxcar + 1);
      final window = allPcts.sublist(start, i + 1);
      final avg = window.reduce((a, b) => a + b) / window.length;
      boxcarSpots.add(FlSpot(i.toDouble(), avg));
    }
    lineBars.add(LineChartBarData(
      spots: boxcarSpots,
      color: Colors.grey,
      barWidth: 2,
      dotData: const FlDotData(show: false),
      dashArray: [6, 4],
      isCurved: true,
    ));

    final legend = <Widget>[
      for (var di = 0; di < distances.length; di++) ...[
        Container(width: 12, height: 12,
            decoration: BoxDecoration(
              color: _palette[di % _palette.length],
              shape: BoxShape.circle,
            )),
        const SizedBox(width: 4),
        Text('${distances[di].toStringAsFixed(0)} ft',
            style: const TextStyle(fontSize: 11)),
        const SizedBox(width: 10),
      ],
      Container(width: 14, height: 3, color: Colors.grey),
      const SizedBox(width: 4),
      const Text('$_boxcar-batch avg', style: TextStyle(fontSize: 11)),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 8, bottom: 8),
              child: Text('Make % per Batch',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ),
            SizedBox(
              height: 180,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: 100,
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    bottomTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 25,
                        getTitlesWidget: (val, meta) {
                          if (val != 25 && val != 50 && val != 75) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            '${val.toInt()}%',
                            style: const TextStyle(fontSize: 9),
                          );
                        },
                        reservedSize: 32,
                      ),
                    ),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  lineBarsData: lineBars,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: legend,
            ),
          ],
        ),
      ),
    );
  }
}

