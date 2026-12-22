import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../../domain/elo_service.dart';
import '../../domain/models.dart';
import '../../providers/club_providers.dart';

class RecordMatchScreen extends ConsumerStatefulWidget {
  const RecordMatchScreen({super.key});

  @override
  ConsumerState<RecordMatchScreen> createState() => _RecordMatchScreenState();
}

class _RecordMatchScreenState extends ConsumerState<RecordMatchScreen> {
  int? _whiteId;
  int? _blackId;
  MatchResult _result = MatchResult.whiteWin;
  String? _error;
  bool _saving = false;

  Future<void> _saveMatch() async {
    if (_whiteId == null || _blackId == null) {
      setState(() => _error = 'Pilih pemain Putih dan Hitam dulu');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final calc = await ref.read(clubControllerProvider).recordMatch(
            whitePlayerId: _whiteId!,
            blackPlayerId: _blackId!,
            result: _result,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Tersimpan! Putih: ${calc.whiteAfter} (${calc.whiteDelta >= 0 ? "+" : ""}${calc.whiteDelta}), '
              'Hitam: ${calc.blackAfter} (${calc.blackDelta >= 0 ? "+" : ""}${calc.blackDelta})',
            ),
          ),
        );
      }
    } on SelfMatchException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Gagal menyimpan pertandingan: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final playersAsync = ref.watch(standingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Catat Pertandingan'),
            Text('Permanen, tidak bisa diubah', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: ChessTokens.textSecondary)),
          ],
        ),
      ),
      body: playersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (players) {
          final hasEnough = players.length >= 2;
          if (_whiteId != null && !players.any((p) => p.id == _whiteId)) _whiteId = null;
          if (_blackId != null && !players.any((p) => p.id == _blackId)) _blackId = null;

          final whitePlayer = _whiteId == null
              ? null
              : players.where((p) => p.id == _whiteId).firstOrNull;
          final blackPlayer = _blackId == null
              ? null
              : players.where((p) => p.id == _blackId).firstOrNull;

          EloCalculation? preview;
          if (whitePlayer != null && blackPlayer != null && whitePlayer.id != blackPlayer.id) {
            preview = EloService.calculateMatch(
              whiteId: whitePlayer.id,
              whiteRating: whitePlayer.rating,
              whiteGamesPlayed: whitePlayer.gamesPlayed,
              blackId: blackPlayer.id,
              blackRating: blackPlayer.rating,
              blackGamesPlayed: blackPlayer.gamesPlayed,
              result: _result,
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (!hasEnough)
                Container(
                  key: const Key('need_two_players_banner'),
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ChessTokens.goldSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Minimal butuh 2 pemain untuk mencatat pertandingan',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ChessTokens.gold),
                  ),
                ),
              if (_error != null)
                Container(
                  key: const Key('match_error_banner'),
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ChessTokens.statusLossSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ChessTokens.statusLoss),
                  ),
                ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pemain Putih', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ChessTokens.textSecondary)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        key: const Key('white_player_dropdown'),
                        value: _whiteId,
                        hint: const Text('Pilih pemain Putih'),
                        items: players.map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.name} (${p.rating} · K=${p.kFactor})'),
                        )).toList(),
                        onChanged: hasEnough ? (v) {
                          setState(() {
                            _whiteId = v;
                            if (_blackId == v) _blackId = null;
                            _error = null;
                          });
                        } : null,
                      ),
                      const SizedBox(height: 14),
                      const Text('Pemain Hitam', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ChessTokens.textSecondary)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        key: const Key('black_player_dropdown'),
                        value: _blackId,
                        hint: const Text('Pilih pemain Hitam'),
                        items: players.map((p) {
                          final disabled = p.id == _whiteId;
                          return DropdownMenuItem(
                            value: p.id,
                            enabled: !disabled,
                            child: Text(
                              disabled ? '${p.name} (sudah dipilih di Putih)' : '${p.name} (${p.rating} · K=${p.kFactor})',
                              style: TextStyle(color: disabled ? ChessTokens.textSecondary : ChessTokens.textPrimary),
                            ),
                          );
                        }).toList(),
                        onChanged: hasEnough ? (v) {
                          setState(() {
                            _blackId = v;
                            _error = null;
                          });
                        } : null,
                      ),
                      const SizedBox(height: 16),
                      const Text('Hasil Pertandingan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ChessTokens.textSecondary)),
                      const SizedBox(height: 8),
                      SegmentedButton<MatchResult>(
                        key: const Key('match_result_segmented'),
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: MatchResult.whiteWin, label: Text('Putih\n1 - 0', textAlign: TextAlign.center)),
                          ButtonSegment(value: MatchResult.draw, label: Text('Remis\n0.5', textAlign: TextAlign.center)),
                          ButtonSegment(value: MatchResult.blackWin, label: Text('Hitam\n0 - 1', textAlign: TextAlign.center)),
                        ],
                        selected: {_result},
                        onSelectionChanged: (s) => setState(() => _result = s.first),
                      ),
                    ],
                  ),
                ),
              ),
              if (preview != null && whitePlayer != null && blackPlayer != null) ...[
                const SizedBox(height: 12),
                Card(
                  key: const Key('elo_preview_card'),
                  color: ChessTokens.brandSoft.withValues(alpha: 0.45),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Preview Perubahan Rating', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ChessTokens.brandPrimary)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: _PreviewBox(
                              title: 'Putih · ${whitePlayer.name}',
                              before: preview.whiteBefore,
                              after: preview.whiteAfter,
                              delta: preview.whiteDelta,
                              k: preview.whiteK,
                            )),
                            const SizedBox(width: 8),
                            Expanded(child: _PreviewBox(
                              title: 'Hitam · ${blackPlayer.name}',
                              before: preview.blackBefore,
                              after: preview.blackAfter,
                              delta: preview.blackDelta,
                              k: preview.blackK,
                            )),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('save_match_btn'),
                  onPressed: (!hasEnough || _saving || _whiteId == null || _blackId == null) ? null : _saveMatch,
                  child: const Text('Simpan Pertandingan'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PreviewBox extends StatelessWidget {
  const _PreviewBox({required this.title, required this.before, required this.after, required this.delta, required this.k});
  final String title;
  final int before;
  final int after;
  final int delta;
  final int k;

  @override
  Widget build(BuildContext context) {
    final pos = delta >= 0;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ChessTokens.bgSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ChessTokens.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: ChessTokens.textSecondary)),
          const SizedBox(height: 4),
          Text('$before -> $after', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            '${pos ? "+" : ""}$delta (K=$k)',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: pos ? ChessTokens.statusGain : ChessTokens.statusLoss),
          ),
        ],
      ),
    );
  }
}
