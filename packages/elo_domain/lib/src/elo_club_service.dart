import 'elo_calculator.dart';
import 'elo_repository.dart';
import 'exceptions.dart';
import 'models.dart';
import 'standings.dart';

class EloClubService {
  final EloRepository repository;
  final DateTime Function() _now;

  EloClubService(this.repository, {DateTime Function()? clock})
      : _now = clock ?? DateTime.now;

  Future<Player> addPlayer(String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty) {
      throw const InvalidPlayerNameException('Nama pemain tidak boleh kosong.');
    }
    final existing = await repository.findPlayerByName(name);
    if (existing != null) {
      throw InvalidPlayerNameException('Nama pemain "$name" sudah terdaftar.');
    }
    return repository.insertPlayer(
      name: name,
      initialRating: EloCalculator.initialRating,
      createdAt: _now().toUtc(),
    );
  }

  /// Preview Elo calculation for UI before committing a match.
  Future<EloCalculation> previewMatch({
    required int whitePlayerId,
    required int blackPlayerId,
    required MatchResult result,
  }) async {
    if (whitePlayerId == blackPlayerId) {
      throw SelfMatchException(whitePlayerId);
    }
    final white = await repository.findPlayerById(whitePlayerId);
    if (white == null) throw PlayerNotFoundException(whitePlayerId);
    final black = await repository.findPlayerById(blackPlayerId);
    if (black == null) throw PlayerNotFoundException(blackPlayerId);

    return EloCalculator.calculate(white: white, black: black, result: result);
  }

  /// Append-only match recording with domain-layer self-match rejection.
  Future<MatchRecord> recordMatch({
    required int whitePlayerId,
    required int blackPlayerId,
    required MatchResult result,
  }) async {
    if (whitePlayerId == blackPlayerId) {
      throw SelfMatchException(whitePlayerId);
    }

    final white = await repository.findPlayerById(whitePlayerId);
    if (white == null) throw PlayerNotFoundException(whitePlayerId);
    final black = await repository.findPlayerById(blackPlayerId);
    if (black == null) throw PlayerNotFoundException(blackPlayerId);

    final calc = EloCalculator.calculate(
      white: white,
      black: black,
      result: result,
    );

    final updatedWhite = white.copyWith(
      rating: calc.whiteRatingAfter,
      gamesPlayed: white.gamesPlayed + 1,
      wins: white.wins + (result == MatchResult.whiteWin ? 1 : 0),
      draws: white.draws + (result == MatchResult.draw ? 1 : 0),
      losses: white.losses + (result == MatchResult.blackWin ? 1 : 0),
    );

    final updatedBlack = black.copyWith(
      rating: calc.blackRatingAfter,
      gamesPlayed: black.gamesPlayed + 1,
      wins: black.wins + (result == MatchResult.blackWin ? 1 : 0),
      draws: black.draws + (result == MatchResult.draw ? 1 : 0),
      losses: black.losses + (result == MatchResult.whiteWin ? 1 : 0),
    );

    return repository.commitMatchTransaction(
      updatedWhite: updatedWhite,
      updatedBlack: updatedBlack,
      result: result,
      whiteRatingBefore: white.rating,
      blackRatingBefore: black.rating,
      whiteK: calc.whiteK,
      blackK: calc.blackK,
      playedAt: _now().toUtc(),
    );
  }

  Future<List<Player>> getStandings() async {
    final players = await repository.listPlayers();
    return sortStandings(players);
  }

  Future<List<RatingHistoryEntry>> getPlayerHistory(int playerId) async {
    final player = await repository.findPlayerById(playerId);
    if (player == null) throw PlayerNotFoundException(playerId);
    return repository.listRatingHistoryForPlayer(playerId);
  }

  Future<List<int>> getPlayerChartPoints(int playerId) async {
    final history = await getPlayerHistory(playerId);
    return buildRatingChartPoints(history: history);
  }
}
