enum MatchResult {
  whiteWin('white_win', 1.0, 0.0, 'Putih Menang (1 - 0)'),
  draw('draw', 0.5, 0.5, 'Remis (0.5 - 0.5)'),
  blackWin('black_win', 0.0, 1.0, 'Hitam Menang (0 - 1)');

  const MatchResult(this.code, this.whiteScore, this.blackScore, this.label);

  final String code;
  final double whiteScore;
  final double blackScore;
  final String label;

  static MatchResult fromCode(String code) {
    return MatchResult.values.firstWhere((e) => e.code == code);
  }
}

class Player {
  const Player({
    required this.id,
    required this.name,
    required this.rating,
    required this.gamesPlayed,
    required this.wins,
    required this.draws,
    required this.losses,
    required this.createdAt,
    this.lastDelta,
  });

  final int id;
  final String name;
  final int rating;
  final int gamesPlayed;
  final int wins;
  final int draws;
  final int losses;
  final DateTime createdAt;
  final int? lastDelta;

  int get kFactor => gamesPlayed < 30 ? 40 : 20;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  factory Player.fromMap(Map<String, Object?> map, {int? lastDelta}) {
    return Player(
      id: map['id'] as int,
      name: map['name'] as String,
      rating: map['rating'] as int,
      gamesPlayed: map['games_played'] as int,
      wins: map['wins'] as int,
      draws: map['draws'] as int,
      losses: map['losses'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
      lastDelta: lastDelta ?? map['last_delta'] as int?,
    );
  }
}

class EloCalculation {
  const EloCalculation({
    required this.whiteBefore,
    required this.whiteAfter,
    required this.whiteDelta,
    required this.whiteK,
    required this.blackBefore,
    required this.blackAfter,
    required this.blackDelta,
    required this.blackK,
  });

  final int whiteBefore;
  final int whiteAfter;
  final int whiteDelta;
  final int whiteK;
  final int blackBefore;
  final int blackAfter;
  final int blackDelta;
  final int blackK;
}

class RatingHistoryEntry {
  const RatingHistoryEntry({
    required this.id,
    required this.playerId,
    required this.matchId,
    required this.ratingBefore,
    required this.ratingAfter,
    required this.delta,
    required this.recordedAt,
    this.opponentName,
    this.opponentRatingBefore,
    this.playedAsWhite,
    this.result,
  });

  final int id;
  final int playerId;
  final int? matchId;
  final int ratingBefore;
  final int ratingAfter;
  final int delta;
  final DateTime recordedAt;
  final String? opponentName;
  final int? opponentRatingBefore;
  final bool? playedAsWhite;
  final MatchResult? result;
}

class PlayerDetailData {
  const PlayerDetailData({
    required this.player,
    required this.rank,
    required this.history,
    required this.chartPoints,
  });

  final Player player;
  final int rank;
  final List<RatingHistoryEntry> history; // newest first
  final List<int> chartPoints; // oldest first, starting at 1200
}
