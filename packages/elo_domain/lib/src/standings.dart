import 'elo_calculator.dart';
import 'models.dart';

/// Standings sort: rating DESC, games_played DESC, name ASC (case-insensitive, then exact).
List<Player> sortStandings(Iterable<Player> players) {
  final list = List<Player>.from(players);
  list.sort((a, b) {
    final byRating = b.rating.compareTo(a.rating);
    if (byRating != 0) return byRating;
    final byGames = b.gamesPlayed.compareTo(a.gamesPlayed);
    if (byGames != 0) return byGames;
    final byNameLower = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    if (byNameLower != 0) return byNameLower;
    return a.name.compareTo(b.name);
  });
  return list;
}

/// Builds chart series starting from initialRating followed by each match's ratingAfter.
List<int> buildRatingChartPoints({
  int initialRating = EloCalculator.initialRating,
  required List<RatingHistoryEntry> history,
}) {
  return <int>[
    initialRating,
    for (final entry in history) entry.ratingAfter,
  ];
}
