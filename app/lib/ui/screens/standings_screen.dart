import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../domain/models.dart';
import '../../providers/club_providers.dart';

class StandingsScreen extends ConsumerWidget {
  const StandingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standingsAsync = ref.watch(standingsProvider);
    final matchCountAsync = ref.watch(matchCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Klasemen Klub'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              label: const Text('Tersimpan lokal', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: ChessTokens.brandPrimary)),
              backgroundColor: ChessTokens.brandSoft,
              side: BorderSide.none,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: standingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (players) {
          final matches = matchCountAsync.valueOrNull ?? 0;
          final avgElo = players.isEmpty
              ? 1200
              : (players.map((p) => p.rating).reduce((a, b) => a + b) / players.length).round();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  _SummaryTile(label: 'Pemain', value: '${players.length}'),
                  const SizedBox(width: 8),
                  _SummaryTile(label: 'Pertandingan', value: '$matches'),
                  const SizedBox(width: 8),
                  _SummaryTile(label: 'Rata-rata Elo', value: '$avgElo', highlight: true),
                ],
              ),
              const SizedBox(height: 16),
              if (players.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.emoji_events_outlined, size: 40, color: ChessTokens.textSecondary),
                        const SizedBox(height: 10),
                        const Text(
                          'Belum ada pemain. Tambahkan pemain dulu untuk melihat klasemen.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: ChessTokens.textSecondary),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          key: const Key('empty_add_player_btn'),
                          onPressed: () => context.go('/players'),
                          child: const Text('Tambah Pemain'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...List.generate(players.length, (i) {
                  final player = players[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _LeaderboardRow(
                      rank: i + 1,
                      player: player,
                      onTap: () => context.push('/players/${player.id}'),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.value, this.highlight = false});
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: ChessTokens.textSecondary)),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: highlight ? ChessTokens.brandPrimary : ChessTokens.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.rank, required this.player, required this.onTap});
  final int rank;
  final Player player;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final delta = player.lastDelta;
    final deltaText = delta == null ? '-' : (delta > 0 ? '+$delta' : '$delta');
    final deltaBg = delta == null || delta == 0
        ? ChessTokens.bgSubtle
        : (delta > 0 ? ChessTokens.statusGainSoft : ChessTokens.statusLossSoft);
    final deltaFg = delta == null || delta == 0
        ? ChessTokens.textSecondary
        : (delta > 0 ? ChessTokens.statusGain : ChessTokens.statusLoss);

    return Card(
      key: Key('standing_row_${player.id}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: rank == 1 ? ChessTokens.goldSoft : ChessTokens.bgSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$rank',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: rank == 1 ? ChessTokens.gold : ChessTokens.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${player.gamesPlayed} laga · K=${player.kFactor}',
                      style: const TextStyle(fontSize: 12, color: ChessTokens.textSecondary),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${player.rating}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: deltaBg, borderRadius: BorderRadius.circular(999)),
                    child: Text(
                      deltaText,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: deltaFg),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, size: 18, color: ChessTokens.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
