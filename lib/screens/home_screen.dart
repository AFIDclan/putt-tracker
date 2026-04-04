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

  static const double _focusDistance = 30.0;

  double? _makePctForDistance(Session session, double distance) {
    var throws = 0;
    var makes = 0;
    for (final batch in session.batches) {
      if (batch.distance != distance) continue;
      throws += batch.throws;
      makes += batch.makes;
    }
    if (throws == 0) return null;
    return makes / throws * 100;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SessionProvider>(
      builder: (context, sp, _) {
        final sessions = sp.sessions;
        final lifetimeThrows30 = sessions.fold<int>(0, (sum, session) {
          return sum +
              session.batches
                  .where((batch) => batch.distance == _focusDistance)
                  .fold<int>(0, (batchSum, batch) => batchSum + batch.throws);
        });
        final lifetimeMakes30 = sessions.fold<int>(0, (sum, session) {
          return sum +
              session.batches
                  .where((batch) => batch.distance == _focusDistance)
                  .fold<int>(0, (batchSum, batch) => batchSum + batch.makes);
        });
        final lifetimePct30 = lifetimeThrows30 == 0
            ? null
            : lifetimeMakes30 / lifetimeThrows30 * 100;
        final sessionsWith30 = sessions
            .where((session) =>
                _makePctForDistance(session, _focusDistance) != null)
            .toList();
        final bestSession30 = sessionsWith30.isEmpty
            ? null
            : sessionsWith30.reduce(
                (a, b) => _makePctForDistance(a, _focusDistance)! >=
                        _makePctForDistance(b, _focusDistance)!
                    ? a
                    : b,
              );

        int streak = 0;
        for (final session in sessions) {
          final pct30 = _makePctForDistance(session, _focusDistance);
          if (pct30 != null && pct30 >= 50) {
            streak++;
          } else {
            break;
          }
        }

        final cutoff30 = DateTime.now().subtract(const Duration(days: 30));
        final recent30 = sessions
            .where((session) => session.date.isAfter(cutoff30))
            .where((session) =>
                _makePctForDistance(session, _focusDistance) != null)
            .toList();
        final avg30 = recent30.isEmpty
            ? null
            : recent30.fold<double>(
                  0,
                  (sum, session) =>
                      sum + _makePctForDistance(session, _focusDistance)!,
                ) /
                recent30.length;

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
                      label: '30 ft %',
                      value: lifetimePct30 == null
                          ? '—'
                          : '${lifetimePct30.toStringAsFixed(1)}%',
                      subtitle: 'lifetime',
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'Best 30 ft',
                      value: bestSession30 == null
                          ? '—'
                          : '${_makePctForDistance(bestSession30, _focusDistance)!.toStringAsFixed(1)}%',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Secondary stats row
                Row(
                  children: [
                    _StatCard(
                      label: '30 ft Streak',
                      value: streak == 0
                          ? '—'
                          : '$streak ${streak == 1 ? 'session' : 'sessions'}',
                      subtitle: '≥50% in a row',
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: '30-Day 30 ft',
                      value: avg30 == null
                          ? '—'
                          : '${avg30.toStringAsFixed(1)}%',
                      subtitle: '30 ft only',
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
