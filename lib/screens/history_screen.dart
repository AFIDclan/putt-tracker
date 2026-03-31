import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/session.dart';
import '../providers/session_provider.dart';
import 'session_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session History'),
        actions: [
          Consumer<SessionProvider>(
            builder: (context, sp, _) => IconButton(
              icon: const Icon(Icons.download_outlined),
              tooltip: 'Export CSV',
              onPressed: sp.sessions.isEmpty
                  ? null
                  : () => _exportCsv(context, sp.sessions),
            ),
          ),
        ],
      ),
      body: Consumer<SessionProvider>(
        builder: (context, sp, _) {
          final sessions = sp.sessions;
          if (sessions.isEmpty) {
            return const Center(child: Text('No sessions yet.'));
          }
          return ListView.separated(
            itemCount: sessions.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) =>
                _SessionHistoryTile(session: sessions[i]),
          );
        },
      ),
    );
  }

  Future<void> _exportCsv(BuildContext context, List<Session> sessions) async {
    final buf = StringBuffer();

    // Session summary header
    buf.writeln(
        'Date,Basket,Wind Level,Total Throws,Total Makes,Make %,Notes');
    final dateFmt = DateFormat('yyyy-MM-dd');
    for (final s in sessions) {
      final date = dateFmt.format(s.date);
      final basket = (s.basketName ?? '').replaceAll('"', '""');
      final notes = (s.notes ?? '').replaceAll('"', '""');
      buf.writeln(
        '"$date","$basket",${s.windLevel ?? ''},'
        '${s.totalThrows},${s.totalMakes},'
        '${s.makePercentage.toStringAsFixed(1)},"$notes"',
      );
    }

    buf.writeln();

    // Batch-level detail header
    buf.writeln('Session Date,Batch #,Distance (ft),Throws,Makes,Make %');
    for (final s in sessions) {
      final date = dateFmt.format(s.date);
      for (var i = 0; i < s.batches.length; i++) {
        final b = s.batches[i];
        buf.writeln(
          '"$date",${i + 1},${b.distance.toStringAsFixed(0)},'
          '${b.throws},${b.makes},${b.makePercentage.toStringAsFixed(1)}',
        );
      }
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/putt_tracker_export.csv');
    await file.writeAsString(buf.toString());

    if (!context.mounted) return;

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: 'Putt Tracker Data Export',
    );
  }
}

class _SessionHistoryTile extends StatelessWidget {
  final Session session;

  const _SessionHistoryTile({required this.session});

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEE, MMM d, y').format(session.date);
    final pct = session.makePercentage;
    final color = pct >= 70
        ? Colors.green
        : pct >= 50
            ? Colors.orange
            : Colors.red;

    return ListTile(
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
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (session.photoPath != null && File(session.photoPath!).existsSync())
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Icon(Icons.photo, size: 16),
            ),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SessionDetailScreen(session: session),
        ),
      ),
    );
  }
}

