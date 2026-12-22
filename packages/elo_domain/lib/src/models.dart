enum MatchResult {
  whiteWin('white_win', 1.0, 0.0),
  draw('draw', 0.5, 0.5),
  blackWin('black_win', 0.0, 1.0);

  final String code;
  final double whiteScore;
  final double blackScore;

  const MatchResult(this.code, this.whiteScore, this.blackScore);

  static MatchResult fromCode(String code) {
    for (final value in MatchResult.values) {
      if (value.code == code) return value;
    }
    throw ArgumentError.value(code, 'code', 'Unknown MatchResult code');
  }
}

class Player {
  final int id;
  final String name;
  final int rating;
  final int gamesPlayed;
  final int wins;
  final int draws;
  final int losses;
  final DateTime createdAt;

  const Player({
    required this.id,
    required this.name,
    this.rating = 1200,
    this.gamesPlayed = 0,
    this.wins = 0,
    this.draws = 0,
    this.losses = 0,
    required this.createdAt,
  });

  int get kFactor => gamesPlayed < 30 ? 40 : 20;

  Player copyWith({
    int? id,
    String? name,
    int? rating,
    int? gamesPlayed,
    int? wins,
    int? draws,
    int? losses,
    DateTime? createdAt,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      rating: rating ?? this.rating,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      wins: wins ?? this.wins,
      draws: draws ?? this.draws,
      losses: losses ?? this.losses,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'rating': rating,
        'games_played': gamesPlayed,
        'wins': wins,
        'draws': draws,
        'losses': losses,
        'created_at': createdAt.toUtc().toIso8601String(),
      };

  factory Player.fromMap(Map<String, Object?> map) => Player(
        id: (map['id'] as num).toInt(),
        name: map['name'] as String,
        rating: (map['rating'] as num).toInt(),
        gamesPlayed: (map['games_played'] as num).toInt(),
        wins: (map['wins'] as num).toInt(),
        draws: (map['draws'] as num).toInt(),
        losses: (map['losses'] as num).toInt(),
        createdAt: DateTime.parse(map['created_at'] as String),
      );
}

class MatchRecord {
  final int id;
  final int whitePlayerId;
  final int blackPlayerId;
  final MatchResult result;
  final int whiteRatingBefore;
  final int whiteRatingAfter;
  final int blackRatingBefore;
  final int blackRatingAfter;
  final int whiteK;
  final int blackK;
  final DateTime playedAt;

  const MatchRecord({
    required this.id,
    required this.whitePlayerId,
    required this.blackPlayerId,
    required this.result,
    required this.whiteRatingBefore,
    required this.whiteRatingAfter,
    required this.blackRatingBefore,
    required this.blackRatingAfter,
    required this.whiteK,
    required this.blackK,
    required this.playedAt,
  });

  int get whiteDelta => whiteRatingAfter - whiteRatingBefore;
  int get blackDelta => blackRatingAfter - blackRatingBefore;

  Map<String, Object?> toMap() => {
        'id': id,
        'white_player_id': whitePlayerId,
        'black_player_id': blackPlayerId,
        'result': result.code,
        'white_rating_before': whiteRatingBefore,
        'white_rating_after': whiteRatingAfter,
        'black_rating_before': blackRatingBefore,
        'black_rating_after': blackRatingAfter,
        'white_k': whiteK,
        'black_k': blackK,
        'played_at': playedAt.toUtc().toIso8601String(),
      };

  factory MatchRecord.fromMap(Map<String, Object?> map) => MatchRecord(
        id: (map['id'] as num).toInt(),
        whitePlayerId: (map['white_player_id'] as num).toInt(),
        blackPlayerId: (map['black_player_id'] as num).toInt(),
        result: MatchResult.fromCode(map['result'] as String),
        whiteRatingBefore: (map['white_rating_before'] as num).toInt(),
        whiteRatingAfter: (map['white_rating_after'] as num).toInt(),
        blackRatingBefore: (map['black_rating_before'] as num).toInt(),
        blackRatingAfter: (map['black_rating_after'] as num).toInt(),
        whiteK: (map['white_k'] as num).toInt(),
        blackK: (map['black_k'] as num).toInt(),
        playedAt: DateTime.parse(map['played_at'] as String),
      );
}

class RatingHistoryEntry {
  final int id;
  final int playerId;
  final int? matchId;
  final int ratingBefore;
  final int ratingAfter;
  final int delta;
  final DateTime recordedAt;

  const RatingHistoryEntry({
    required this.id,
    required this.playerId,
    this.matchId,
    required this.ratingBefore,
    required this.ratingAfter,
    required this.delta,
    required this.recordedAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'player_id': playerId,
        'match_id': matchId,
        'rating_before': ratingBefore,
        'rating_after': ratingAfter,
        'delta': delta,
        'recorded_at': recordedAt.toUtc().toIso8601String(),
      };

  factory RatingHistoryEntry.fromMap(Map<String, Object?> map) =>
      RatingHistoryEntry(
        id: (map['id'] as num).toInt(),
        playerId: (map['player_id'] as num).toInt(),
        matchId: map['match_id'] == null ? null : (map['match_id'] as num).toInt(),
        ratingBefore: (map['rating_before'] as num).toInt(),
        ratingAfter: (map['rating_after'] as num).toInt(),
        delta: (map['delta'] as num).toInt(),
        recordedAt: DateTime.parse(map['recorded_at'] as String),
      );
}

class EloCalculation {
  final int whiteK;
  final int blackK;
  final double whiteExpected;
  final double blackExpected;
  final int whiteRatingBefore;
  final int whiteRatingAfter;
  final int blackRatingBefore;
  final int blackRatingAfter;

  const EloCalculation({
    required this.whiteK,
    required this.blackK,
    required this.whiteExpected,
    required this.blackExpected,
    required this.whiteRatingBefore,
    required this.whiteRatingAfter,
    required this.blackRatingBefore,
    required this.blackRatingAfter,
  });

  int get whiteDelta => whiteRatingAfter - whiteRatingBefore;
  int get blackDelta => blackRatingAfter - blackRatingBefore;
}
