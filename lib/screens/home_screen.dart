import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/session_provider.dart';
import '../models/session.dart';
import '../widgets/disc_golf_logo.dart';
import 'session_screen.dart';
import 'stats_screen.dart';
import 'history_screen.dart';
import 'baskets_screen.dart';
import 'session_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SessionProvider>(
      builder: (context, sp, _) {
        final sessions = sp.sessions;
        final lifetimeThrows =
            sessions.fold<int>(0, (s, sess) => s + sess.totalThrows);
        final lifetimeMakes =
            sessions.fold<int>(0, (s, sess) => s + sess.totalMakes);
        final lifetimePct = lifetimeThrows == 0
            ? 0.0
            : lifetimeMakes / lifetimeThrows * 100;
        final bestSession = sessions.isEmpty
            ? null
            : sessions
                .reduce((a, b) => a.makePercentage >= b.makePercentage ? a : b);

        // ── 4 extra stats ──────────────────────────────────────────────────

        // 1. Current hot streak (consecutive sessions >= 50%)
        int streak = 0;
        for (final s in sessions) {
          if (s.makePercentage >= 50) {
            streak++;
          } else {
            break;
          }
        }

        // 2. Rolling 30-day average
        final cutoff30 = DateTime.now().subtract(const Duration(days: 30));
        final recent30 =
            sessions.where((s) => s.date.isAfter(cutoff30)).toList();
        final avg30 = recent30.isEmpty
            ? null
            : recent30.fold<double>(0, (s, sess) => s + sess.makePercentage) /
                recent30.length;

        // 3. Consistency — standard deviation of session make %
        String stdDevLabel = '—';
        if (sessions.length >= 2) {
          final mean = sessions.fold<double>(
                  0, (s, sess) => s + sess.makePercentage) /
              sessions.length;
          final variance = sessions.fold<double>(
                  0, (s, sess) => s + pow(sess.makePercentage - mean, 2)) /
              sessions.length;
          stdDevLabel = '±${sqrt(variance).toStringAsFixed(1)}pp';
        }

        // 4. Best distance (highest make % with >= 10 throws total)
        final distMap = <double, (int throws, int makes)>{};
        for (final s in sessions) {
          for (final b in s.batches) {
            final t = distMap[b.distance] ?? (0, 0);
            distMap[b.distance] = (t.$1 + b.throws, t.$2 + b.makes);
          }
        }
        double bestDistPct = -1;
        double? bestDistFt;
        distMap.forEach((dist, totals) {
          if (totals.$1 >= 10) {
            final pct = totals.$2 / totals.$1 * 100;
            if (pct > bestDistPct) {
              bestDistPct = pct;
              bestDistFt = dist;
            }
          }
        });
        final bestDistLabel =
            bestDistFt != null ? '${bestDistFt!.toStringAsFixed(0)} ft' : '—';

        return Scaffold(
          appBar: AppBar(
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: DiscGolfLogoWidget(size: 36),
            ),
            title: const Text('Putt Tracker'),
            actions: [
              IconButton(
                icon: const Icon(Icons.bar_chart),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StatsScreen()),
                ),
                tooltip: 'Stats',
              ),
              IconButton(
                icon: const Icon(Icons.history),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HistoryScreen()),
                ),
                tooltip: 'History',
              ),
              IconButton(
                icon: const Icon(Icons.sports_golf),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BasketsScreen()),
                ),
                tooltip: 'Baskets',
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => context.read<SessionProvider>().load(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Primary stat row
                Row(
                  children: [
                    _StatCard(
                      label: 'Sessions',
                      value: sessions.length.toString(),
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'Lifetime %',
                      value: '${lifetimePct.toStringAsFixed(1)}%',
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'Best Session',
                      value: bestSession == null
                          ? '—'
                          : '${bestSession.makePercentage.toStringAsFixed(1)}%',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Secondary stats 2×2 grid
                Row(
                  children: [
                    _StatCard(
                      label: 'Hot Streak',
                      value: streak == 0
                          ? '—'
                          : '$streak ${streak == 1 ? 'session' : 'sessions'}',
                      subtitle: '≥50% in a row',
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: '30-Day Avg',
                      value: avg30 == null
                          ? '—'
                          : '${avg30.toStringAsFixed(1)}%',
                      subtitle:
                          '${recent30.length} session${recent30.length == 1 ? '' : 's'}',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _StatCard(
                      label: 'Consistency',
                      value: stdDevLabel,
                      subtitle: 'std dev (lower = steadier)',
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'Best Distance',
                      value: bestDistLabel,
                      subtitle: bestDistFt != null
                          ? '${bestDistPct.toStringAsFixed(0)}% avg'
                          : 'need ≥10 throws',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Recent Sessions',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (sessions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'No sessions yet.\nTap + to start one!',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  )
                else
                  ...sessions.take(5).map((s) => _SessionTile(session: s)),
                if (sessions.length > 5)
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HistoryScreen()),
                    ),
                    child: const Text('View all sessions →'),
                  ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              context.read<SessionProvider>().startSession();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SessionScreen()),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('New Session'),
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;

  const _StatCard({required this.label, required this.value, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 9,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurfaceVariant
                        .withValues(alpha: 0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final Session session;

  const _SessionTile({required this.session});

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('MMM d, y').format(session.date);
    final pct = session.makePercentage;
    final color = pct >= 70
        ? Colors.green
        : pct >= 50
            ? Colors.orange
            : Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.2),
          child: Text(
            '${pct.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(date),
        subtitle: Text(
          '${session.totalMakes}/${session.totalThrows} makes'
          '${session.basketName != null ? ' • ${session.basketName}' : ''}'
          '${session.windLevel != null ? ' • Wind ${session.windLevel}' : ''}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SessionDetailScreen(session: session),
          ),
        ),
      ),
    );
  }
}
