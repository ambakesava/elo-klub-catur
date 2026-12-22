import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/chess_database.dart';
import '../domain/models.dart';

final chessDatabaseProvider = Provider<ChessDatabase>((ref) {
  final db = ChessDatabase();
  ref.onDispose(db.close);
  return db;
});

final standingsProvider = FutureProvider<List<Player>>((ref) async {
  return ref.watch(chessDatabaseProvider).getStandings();
});

final matchCountProvider = FutureProvider<int>((ref) async {
  return ref.watch(chessDatabaseProvider).getMatchCount();
});

final playerDetailProvider = FutureProvider.family<PlayerDetailData, int>((ref, id) async {
  return ref.watch(chessDatabaseProvider).getPlayerDetail(id);
});

class ClubController {
  ClubController(this._ref);
  final Ref _ref;

  Future<Player> addPlayer(String name) async {
    final db = _ref.read(chessDatabaseProvider);
    final player = await db.addPlayer(name);
    _ref.invalidate(standingsProvider);
    return player;
  }

  Future<EloCalculation> recordMatch({
    required int whitePlayerId,
    required int blackPlayerId,
    required MatchResult result,
  }) async {
    final db = _ref.read(chessDatabaseProvider);
    final calc = await db.recordMatch(
      whitePlayerId: whitePlayerId,
      blackPlayerId: blackPlayerId,
      result: result,
    );
    _ref.invalidate(standingsProvider);
    _ref.invalidate(matchCountProvider);
    _ref.invalidate(playerDetailProvider(whitePlayerId));
    _ref.invalidate(playerDetailProvider(blackPlayerId));
    return calc;
  }
}

final clubControllerProvider = Provider<ClubController>((ref) => ClubController(ref));
