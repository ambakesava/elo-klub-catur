import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../../domain/models.dart';
import '../../providers/club_providers.dart';
import '../widgets/rating_chart.dart';

class PlayerDetailScreen extends ConsumerWidget {
  const PlayerDetailScreen({super.key, required this.playerId});
  final int playerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(playerDetailProvider(playerId));

    return detailAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(appBar: AppBar(), body: Center(child: Text('Error: $e'))),
      data: (data) {
        final p = data.player;
        return Scaffold(
          appBar: AppBar(title: Text(p.name)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                key: const Key('hero_rating_card'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Peringkat #${data.rank} · K=${p.kFactor}',
                              style: const TextStyle(fontSize: 12, color: ChessTokens.textSecondary)),
                          const SizedBox(height: 4),
                          Text(
                            '${p.rating}',
                            key: const Key('detail_current_rating'),
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: ChessTokens.brandPrimary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text('${p.wins}M · ${p.draws}R · ${p.losses}K (${p.gamesPlayed} laga)',
                              style: const TextStyle(fontSize: 12, color: ChessTokens.textSecondary)),
                        ],
                      ),
                      Chip(
                        label: Text('K=${p.kFactor}', style: const TextStyle(fontWeight: FontWeight.w700, color: ChessTokens.brandPrimary)),
                        backgroundColor: ChessTokens.brandSoft,
                        side: BorderSide.none,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              RatingChartCard(points: data.chartPoints),
              const SizedBox(height: 12),
              const Text('Riwayat Rating per Pertandingan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (data.history.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: Text('Belum ada pertandingan tercatat.', style: TextStyle(color: ChessTokens.textSecondary)),
                    ),
                  ),
                )
              else
                ...data.history.map((h) {
                  final pos = h.delta >= 0;
                  final side = h.playedAsWhite == true ? 'Putih' : 'Hitam';
                  final resLabel = h.result == MatchResult.draw
                      ? 'Remis'
                      : ((h.playedAsWhite == true && h.result == MatchResult.whiteWin) ||
                              (h.playedAsWhite == false && h.result == MatchResult.blackWin)
                          ? 'Menang'
                          : 'Kalah');
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      key: Key('history_row_${h.id}'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$resLabel vs ${h.opponentName ?? "-"} (${h.opponentRatingBefore ?? "-"})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$side · ${h.ratingBefore} -> ${h.ratingAfter}',
                                    style: const TextStyle(fontSize: 12, color: ChessTokens.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: pos ? ChessTokens.statusGainSoft : ChessTokens.statusLossSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${pos ? "+" : ""}${h.delta}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: pos ? ChessTokens.statusGain : ChessTokens.statusLoss,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
