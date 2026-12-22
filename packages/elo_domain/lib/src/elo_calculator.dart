import 'dart:math' as math;

import 'exceptions.dart';
import 'models.dart';

class EloCalculator {
  static const int initialRating = 1200;
  static const int provisionalGamesLimit = 30;
  static const int provisionalK = 40;
  static const int establishedK = 20;

  /// K = 40 for pre-match games_played < 30 (0..29), K = 20 for >= 30.
  static int kFactorForGames(int preMatchGamesPlayed) {
    if (preMatchGamesPlayed < 0) {
      throw ArgumentError.value(
        preMatchGamesPlayed,
        'preMatchGamesPlayed',
        'Cannot be negative',
      );
    }
    return preMatchGamesPlayed < provisionalGamesLimit
        ? provisionalK
        : establishedK;
  }

  /// E_A = 1 / (1 + 10^((R_B - R_A) / 400))
  static double expectedScore(int ratingA, int ratingB) {
    return 1.0 / (1.0 + math.pow(10.0, (ratingB - ratingA) / 400.0));
  }

  /// R_new = round(R_old + K * (score - E)) using Dart num.round() (half away from zero).
  static int newRating({
    required int oldRating,
    required int kFactor,
    required double actualScore,
    required double expected,
  }) {
    return (oldRating + kFactor * (actualScore - expected)).round();
  }

  /// Computes simultaneous Elo update for White and Black from pre-match ratings.
  /// Rejects self-match at the domain layer.
  static EloCalculation calculate({
    required Player white,
    required Player black,
    required MatchResult result,
  }) {
    if (white.id == black.id) {
      throw SelfMatchException(white.id);
    }

    final whiteK = kFactorForGames(white.gamesPlayed);
    final blackK = kFactorForGames(black.gamesPlayed);

    final whiteExpected = expectedScore(white.rating, black.rating);
    final blackExpected = expectedScore(black.rating, white.rating);

    final whiteAfter = newRating(
      oldRating: white.rating,
      kFactor: whiteK,
      actualScore: result.whiteScore,
      expected: whiteExpected,
    );
    final blackAfter = newRating(
      oldRating: black.rating,
      kFactor: blackK,
      actualScore: result.blackScore,
      expected: blackExpected,
    );

    return EloCalculation(
      whiteK: whiteK,
      blackK: blackK,
      whiteExpected: whiteExpected,
      blackExpected: blackExpected,
      whiteRatingBefore: white.rating,
      whiteRatingAfter: whiteAfter,
      blackRatingBefore: black.rating,
      blackRatingAfter: blackAfter,
    );
  }
}
