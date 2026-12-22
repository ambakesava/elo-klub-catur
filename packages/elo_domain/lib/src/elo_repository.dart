import 'models.dart';

/// Persistence contract for Rating Elo Klub Catur (append-only matches).
/// Implemented with sqflite in the Flutter app, and in-memory/file in tests.
abstract class EloRepository {
  Future<Player> insertPlayer({
    required String name,
    required int initialRating,
    required DateTime createdAt,
  });

  Future<Player?> findPlayerById(int id);
  Future<Player?> findPlayerByName(String name);
  Future<List<Player>> listPlayers();
  Future<List<MatchRecord>> listMatches();
  Future<List<RatingHistoryEntry>> listRatingHistoryForPlayer(int playerId);

  /// Atomically inserts the match, updates both players, and appends 2 rating_history rows.
  Future<MatchRecord> commitMatchTransaction({
    required Player updatedWhite,
    required Player updatedBlack,
    required MatchResult result,
    required int whiteRatingBefore,
    required int blackRatingBefore,
    required int whiteK,
    required int blackK,
    required DateTime playedAt,
  });
}

class InMemoryEloRepository implements EloRepository {
  final List<Player> _players = [];
  final List<MatchRecord> _matches = [];
  final List<RatingHistoryEntry> _history = [];
  int _nextPlayerId = 1;
  int _nextMatchId = 1;
  int _nextHistoryId = 1;

  void seedPlayer(Player player) {
    _players.add(player);
    if (player.id >= _nextPlayerId) {
      _nextPlayerId = player.id + 1;
    }
  }

  @override
  Future<Player> insertPlayer({
    required String name,
    required int initialRating,
    required DateTime createdAt,
  }) async {
    final player = Player(
      id: _nextPlayerId++,
      name: name,
      rating: initialRating,
      gamesPlayed: 0,
      wins: 0,
      draws: 0,
      losses: 0,
      createdAt: createdAt,
    );
    _players.add(player);
    return player;
  }

  @override
  Future<Player?> findPlayerById(int id) async {
    for (final p in _players) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<Player?> findPlayerByName(String name) async {
    final lower = name.trim().toLowerCase();
    for (final p in _players) {
      if (p.name.trim().toLowerCase() == lower) return p;
    }
    return null;
  }

  @override
  Future<List<Player>> listPlayers() async => List<Player>.unmodifiable(_players);

  @override
  Future<List<MatchRecord>> listMatches() async =>
      List<MatchRecord>.unmodifiable(_matches);

  @override
  Future<List<RatingHistoryEntry>> listRatingHistoryForPlayer(
    int playerId,
  ) async {
    return _history.where((e) => e.playerId == playerId).toList(growable: false);
  }

  @override
  Future<MatchRecord> commitMatchTransaction({
    required Player updatedWhite,
    required Player updatedBlack,
    required MatchResult result,
    required int whiteRatingBefore,
    required int blackRatingBefore,
    required int whiteK,
    required int blackK,
    required DateTime playedAt,
  }) async {
    final match = MatchRecord(
      id: _nextMatchId++,
      whitePlayerId: updatedWhite.id,
      blackPlayerId: updatedBlack.id,
      result: result,
      whiteRatingBefore: whiteRatingBefore,
      whiteRatingAfter: updatedWhite.rating,
      blackRatingBefore: blackRatingBefore,
      blackRatingAfter: updatedBlack.rating,
      whiteK: whiteK,
      blackK: blackK,
      playedAt: playedAt,
    );
    _matches.add(match);

    final whiteIdx = _players.indexWhere((p) => p.id == updatedWhite.id);
    final blackIdx = _players.indexWhere((p) => p.id == updatedBlack.id);
    _players[whiteIdx] = updatedWhite;
    _players[blackIdx] = updatedBlack;

    _history.add(
      RatingHistoryEntry(
        id: _nextHistoryId++,
        playerId: updatedWhite.id,
        matchId: match.id,
        ratingBefore: whiteRatingBefore,
        ratingAfter: updatedWhite.rating,
        delta: updatedWhite.rating - whiteRatingBefore,
        recordedAt: playedAt,
      ),
    );
    _history.add(
      RatingHistoryEntry(
        id: _nextHistoryId++,
        playerId: updatedBlack.id,
        matchId: match.id,
        ratingBefore: blackRatingBefore,
        ratingAfter: updatedBlack.rating,
        delta: updatedBlack.rating - blackRatingBefore,
        recordedAt: playedAt,
      ),
    );

    return match;
  }
}
