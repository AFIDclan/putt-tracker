import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../providers/session_provider.dart';
import '../models/session.dart';

enum _TimeRange { week, month, allTime }

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  _TimeRange _range = _TimeRange.allTime;

  List<Session> _filter(List<Session> sessions) {
    final now = DateTime.now();
    return switch (_range) {
      _TimeRange.week =>
        sessions.where((s) => now.difference(s.date).inDays <= 7).toList(),
      _TimeRange.month =>
        sessions.where((s) => now.difference(s.date).inDays <= 30).toList(),
      _TimeRange.allTime => sessions,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: Consumer<SessionProvider>(
        builder: (context, sp, _) {
          final sessions = _filter(sp.sessions);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: SegmentedButton<_TimeRange>(
                  segments: const [
                    ButtonSegment(
                      value: _TimeRange.week,
                      label: Text('7 Days'),
                    ),
                    ButtonSegment(
                      value: _TimeRange.month,
                      label: Text('30 Days'),
                    ),
                    ButtonSegment(
                      value: _TimeRange.allTime,
                      label: Text('All Time'),
                    ),
                  ],
                  selected: {_range},
                  onSelectionChanged: (s) =>
                      setState(() => _range = s.first),
                ),
              ),
              if (sessions.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text('No sessions in this range.'),
                  ),
                )
              else
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _ChartCard(
                        title: 'Make % Over Time by Distance',
                        child: _MakePctLineChart(sessions: sessions),
                      ),
                      const SizedBox(height: 16),
                      _ChartCard(
                        title: 'Make % by Distance',
                        child: _DistanceBarChart(sessions: sessions),
                      ),
                      const SizedBox(height: 16),
                      _ChartCard(
                        title: 'Make % by Basket',
                        child: _BasketBarChart(sessions: sessions),
                      ),
                      const SizedBox(height: 16),
                      _ChartCard(
                        title: 'Make % by Wind Level',
                        child: _WindBarChart(sessions: sessions),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ── Shared helpers ────────────────────────────────────────────────────────────

class _Tally {
  int throws = 0;
  int makes = 0;
  double get pct => throws == 0 ? 0.0 : makes / throws * 100;
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _ChartCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(height: 200, child: child),
          ],
        ),
      ),
    );
  }
}

class _DistanceSessionPoint {
  final int sessionIndex;
  final double makePercentage;

  const _DistanceSessionPoint({
    required this.sessionIndex,
    required this.makePercentage,
  });
}

// ── Make % over time (line chart) ─────────────────────────────────────────────

class _MakePctLineChart extends StatelessWidget {
  final List<Session> sessions;

  const _MakePctLineChart({required this.sessions});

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
    final sorted = [...sessions]..sort((a, b) => a.date.compareTo(b.date));

    final byDistance = <double, List<_DistanceSessionPoint>>{};
    for (var i = 0; i < sorted.length; i++) {
      final perDistance = <double, _Tally>{};
      for (final batch in sorted[i].batches) {
        (perDistance[batch.distance] ??= _Tally())
          ..throws += batch.throws
          ..makes += batch.makes;
      }
      perDistance.forEach((distance, tally) {
        byDistance.putIfAbsent(distance, () => []).add(
              _DistanceSessionPoint(
                sessionIndex: i,
                makePercentage: tally.pct,
              ),
            );
      });
    }

    if (byDistance.isEmpty) {
      return const Center(child: Text('No batch data yet.'));
    }

    final distances = byDistance.keys.toList()..sort();

    final interval =
        sorted.length > 8 ? (sorted.length / 6).ceilToDouble() : 1.0;

    return Column(
      children: [
        Expanded(
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: 100,
              clipData: const FlClipData.all(),
              gridData: FlGridData(
                show: true,
                horizontalInterval: 25,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (v) => FlLine(
                  color: Colors.white10,
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    interval: 25,
                    getTitlesWidget: (v, _) => Text(
                      '${v.toInt()}%',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    interval: interval,
                    getTitlesWidget: (v, meta) {
                      final idx = v.toInt();
                      if (idx < 0 || idx >= sorted.length) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        child: Text(
                          DateFormat('M/d').format(sorted[idx].date),
                          style: const TextStyle(fontSize: 9),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: distances.asMap().entries.map((entry) {
                final index = entry.key;
                final distance = entry.value;
                final points = byDistance[distance]!;
                return LineChartBarData(
                  spots: points
                      .map(
                        (point) => FlSpot(
                          point.sessionIndex.toDouble(),
                          point.makePercentage,
                        ),
                      )
                      .toList(),
                  isCurved: false,
                  color: _palette[index % _palette.length],
                  barWidth: 2.5,
                  dotData: FlDotData(show: points.length <= 12),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 4,
          children: distances.asMap().entries.map((entry) {
            final index = entry.key;
            final distance = entry.value;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _palette[index % _palette.length],
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '${distance.toStringAsFixed(0)} ft',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ── Make % by distance (bar chart) ───────────────────────────────────────────

class _DistanceBarChart extends StatelessWidget {
  final List<Session> sessions;

  const _DistanceBarChart({required this.sessions});

  @override
  Widget build(BuildContext context) {
    final Map<double, _Tally> stats = {};
    for (final s in sessions) {
      for (final b in s.batches) {
        (stats[b.distance] ??= _Tally())
          ..throws += b.throws
          ..makes += b.makes;
      }
    }

    if (stats.isEmpty) {
      return const Center(child: Text('No batch data yet.'));
    }

    final entries = stats.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final barGroups = entries.asMap().entries.map((e) {
      final idx = e.key;
      final tally = e.value.value;
      return BarChartGroupData(
        x: idx,
        barRods: [
          BarChartRodData(
            toY: tally.pct,
            color: Theme.of(context).colorScheme.secondary,
            width: 22,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(4)),
            ),
        ],
      );
    }).toList();

    return BarChart(
      BarChartData(
        maxY: 100,
        barGroups: barGroups,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 25,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: Colors.white10, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: 25,
              getTitlesWidget: (v, _) => Text(
                '${v.toInt()}%',
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, meta) {
                final idx = v.toInt();
                if (idx < 0 || idx >= entries.length) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    "${entries[idx].key.toStringAsFixed(0)}'",
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                BarTooltipItem(
              '${rod.toY.toStringAsFixed(1)}%',
              const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Make % by basket (bar chart) ─────────────────────────────────────────────

class _BasketBarChart extends StatelessWidget {
  final List<Session> sessions;

  const _BasketBarChart({required this.sessions});

  @override
  Widget build(BuildContext context) {
    final Map<String, _Tally> stats = {};
    for (final s in sessions) {
      if (s.basketName == null) continue;
      (stats[s.basketName!] ??= _Tally())
        ..throws += s.totalThrows
        ..makes += s.totalMakes;
    }

    if (stats.isEmpty) {
      return const Center(
        child: Text('Log sessions with a basket to see data.'),
      );
    }

    final entries = stats.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final barGroups = entries.asMap().entries.map((e) {
      final idx = e.key;
      final tally = e.value.value;
      return BarChartGroupData(
        x: idx,
        barRods: [
          BarChartRodData(
            toY: tally.pct,
            color: Theme.of(context).colorScheme.tertiary,
            width: 28,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    }).toList();

    return BarChart(
      BarChartData(
        maxY: 100,
        barGroups: barGroups,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 25,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: Colors.white10, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: 25,
              getTitlesWidget: (v, _) => Text(
                '${v.toInt()}%',
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, meta) {
                final idx = v.toInt();
                if (idx < 0 || idx >= entries.length) {
                  return const SizedBox.shrink();
                }
                final name = entries[idx].key;
                final label =
                    name.length > 9 ? '${name.substring(0, 9)}…' : name;
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 9),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                BarTooltipItem(
              '${entries[groupIndex].key}\n'
              '${rod.toY.toStringAsFixed(1)}%',
              const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Make % by wind level (bar chart) ─────────────────────────────────────────

class _WindBarChart extends StatelessWidget {
  final List<Session> sessions;

  const _WindBarChart({required this.sessions});

  @override
  Widget build(BuildContext context) {
    final Map<int, _Tally> stats = {};
    for (final s in sessions) {
      if (s.windLevel == null) continue;
      (stats[s.windLevel!] ??= _Tally())
        ..throws += s.totalThrows
        ..makes += s.totalMakes;
    }

    if (stats.isEmpty) {
      return const Center(
        child: Text('Log sessions with wind level to see data.'),
      );
    }

    final entries = stats.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final barGroups = entries.asMap().entries.map((e) {
      final idx = e.key;
      final tally = e.value.value;
      return BarChartGroupData(
        x: idx,
        barRods: [
          BarChartRodData(
            toY: tally.pct,
            gradient: LinearGradient(
              colors: [
                Colors.lightBlue.shade300,
                Colors.blue.shade700,
              ],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
            width: 22,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    }).toList();

    return BarChart(
      BarChartData(
        maxY: 100,
        barGroups: barGroups,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 25,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: Colors.white10, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: 25,
              getTitlesWidget: (v, _) => Text(
                '${v.toInt()}%',
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, meta) {
                final idx = v.toInt();
                if (idx < 0 || idx >= entries.length) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    'W${entries[idx].key}',
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                BarTooltipItem(
              'Wind ${entries[groupIndex].key}\n'
              '${rod.toY.toStringAsFixed(1)}%',
              const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ),
    );
  }
}
