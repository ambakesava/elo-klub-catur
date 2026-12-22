import 'dart:math';
import 'models.dart';

class SelfMatchException implements Exception {
  const SelfMatchException([
    this.message = 'Pemain tidak boleh melawan dirinya sendiri',
  ]);
  final String message;

  @override
  String toString() => message;
}

class EloService {
  static const int initialRating = 1200;

  static int kFactor(int preMatchGamesPlayed) {
    return preMatchGamesPlayed < 30 ? 40 : 20;
  }

  static double expectedScore(int ratingA, int ratingB) {
    return 1.0 / (1.0 + pow(10.0, (ratingB - ratingA) / 400.0));
  }

  static EloCalculation calculateMatch({
    required int whiteId,
    required int whiteRating,
    required int whiteGamesPlayed,
    required int blackId,
    required int blackRating,
    required int blackGamesPlayed,
    required MatchResult result,
  }) {
    if (whiteId == blackId) {
      throw const SelfMatchException();
    }

    final whiteK = kFactor(whiteGamesPlayed);
    final blackK = kFactor(blackGamesPlayed);

    final expWhite = expectedScore(whiteRating, blackRating);
    final expBlack = expectedScore(blackRating, whiteRating);

    final whiteAfter =
        (whiteRating + whiteK * (result.whiteScore - expWhite)).round();
    final blackAfter =
        (blackRating + blackK * (result.blackScore - expBlack)).round();

    return EloCalculation(
      whiteBefore: whiteRating,
      whiteAfter: whiteAfter,
      whiteDelta: whiteAfter - whiteRating,
      whiteK: whiteK,
      blackBefore: blackRating,
      blackAfter: blackAfter,
      blackDelta: blackAfter - blackRating,
      blackK: blackK,
    );
  }

  /// Standings order: rating DESC, games_played DESC, name ASC (case-insensitive)
  static List<Player> sortStandings(List<Player> players) {
    final sorted = List<Player>.from(players);
    sorted.sort((a, b) {
      final rCmp = b.rating.compareTo(a.rating);
      if (rCmp != 0) return rCmp;
      final gCmp = b.gamesPlayed.compareTo(a.gamesPlayed);
      if (gCmp != 0) return gCmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return sorted;
  }
}
