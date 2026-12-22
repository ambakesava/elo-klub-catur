import 'dart:convert';
import 'dart:io';

import 'package:elo_domain/elo_domain.dart';
import 'package:test/test.dart';

Map<String, dynamic> _loadFixture(String id) {
  final file = File('../../qa/fixtures.json');
  final root = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final list = (root['fixtures'] as List).cast<Map<String, dynamic>>();
  return list.firstWhere((f) => f['id'] == id);
}

void main() {
  final fixedClock = () => DateTime.utc(2026, 12, 11, 9, 0, 0);

  group('Canonical QA Fixtures (Cut 2026-12-11)', () {
    test('AC-1 / FX-1: new player starts at rating 1200, 0 games, K=40', () async {
      final fx = _loadFixture('FX-1');
      final input = fx['input'] as Map<String, dynamic>;
      final expected = fx['expected'] as Map<String, dynamic>;

      final repo = InMemoryEloRepository();
      final service = EloClubService(repo, clock: fixedClock);

      final player = await service.addPlayer(input['player_name'] as String);

      expect(player.rating, expected['rating']);
      expect(player.gamesPlayed, expected['games_played']);
      expect(player.kFactor, expected['k_factor']);
      expect(player.wins, 0);
      expect(player.draws, 0);
      expect(player.losses, 0);
    });

    test('AC-2 / FX-2: 1200 vs 1200, White wins, K=40 -> A=1220, B=1180', () async {
      final fx = _loadFixture('FX-2');
      final input = fx['input'] as Map<String, dynamic>;
      final expected = fx['expected'] as Map<String, dynamic>;

      final repo = InMemoryEloRepository();
      final service = EloClubService(repo, clock: fixedClock);

      final a = await service.addPlayer(input['white']['name'] as String);
      final b = await service.addPlayer(input['black']['name'] as String);

      final match = await service.recordMatch(
        whitePlayerId: a.id,
        blackPlayerId: b.id,
        result: MatchResult.fromCode(input['result'] as String),
      );

      expect(match.whiteK, expected['white_k']);
      expect(match.blackK, expected['black_k']);
      expect(match.whiteRatingAfter, expected['white_rating_after']);
      expect(match.whiteDelta, expected['white_delta']);
      expect(match.blackRatingAfter, expected['black_rating_after']);
      expect(match.blackDelta, expected['black_delta']);

      final updatedA = await repo.findPlayerById(a.id);
      final updatedB = await repo.findPlayerById(b.id);
      expect(updatedA!.rating, 1220);
      expect(updatedA.wins, 1);
      expect(updatedB!.rating, 1180);
      expect(updatedB.losses, 1);
    });

    test('AC-3 / FX-3: 1400 vs 1200, draw, K=40 -> A=1390, B=1210', () async {
      final fx = _loadFixture('FX-3');
      final input = fx['input'] as Map<String, dynamic>;
      final expected = fx['expected'] as Map<String, dynamic>;

      final repo = InMemoryEloRepository();
      repo.seedPlayer(Player(
        id: 1,
        name: input['white']['name'] as String,
        rating: input['white']['rating'] as int,
        gamesPlayed: input['white']['games_played'] as int,
        createdAt: fixedClock(),
      ));
      repo.seedPlayer(Player(
        id: 2,
        name: input['black']['name'] as String,
        rating: input['black']['rating'] as int,
        gamesPlayed: input['black']['games_played'] as int,
        createdAt: fixedClock(),
      ));

      final service = EloClubService(repo, clock: fixedClock);
      final match = await service.recordMatch(
        whitePlayerId: 1,
        blackPlayerId: 2,
        result: MatchResult.fromCode(input['result'] as String),
      );

      expect(match.whiteK, expected['white_k']);
      expect(match.blackK, expected['black_k']);
      expect(match.whiteRatingAfter, expected['white_rating_after']);
      expect(match.whiteDelta, expected['white_delta']);
      expect(match.blackRatingAfter, expected['black_rating_after']);
      expect(match.blackDelta, expected['black_delta']);
    });

    test('AC-4 / FX-4a: K-factor boundary 29 games (K=40) vs 30 games (K=20)', () async {
      final fx = _loadFixture('FX-4a');
      final input = fx['input'] as Map<String, dynamic>;
      final expected = fx['expected'] as Map<String, dynamic>;

      final repo = InMemoryEloRepository();
      repo.seedPlayer(Player(
        id: 1,
        name: input['white']['name'] as String,
        rating: input['white']['rating'] as int,
        gamesPlayed: input['white']['games_played'] as int,
        createdAt: fixedClock(),
      ));
      repo.seedPlayer(Player(
        id: 2,
        name: input['black']['name'] as String,
        rating: input['black']['rating'] as int,
        gamesPlayed: input['black']['games_played'] as int,
        createdAt: fixedClock(),
      ));

      final service = EloClubService(repo, clock: fixedClock);
      final match = await service.recordMatch(
        whitePlayerId: 1,
        blackPlayerId: 2,
        result: MatchResult.fromCode(input['result'] as String),
      );

      expect(match.whiteK, expected['white_k']);
      expect(match.blackK, expected['black_k']);
      expect(match.whiteRatingAfter, expected['white_rating_after']);
      expect(match.whiteDelta, expected['white_delta']);
      expect(match.blackRatingAfter, expected['black_rating_after']);
      expect(match.blackDelta, expected['black_delta']);

      final whiteAfter = (await repo.findPlayerById(1))!;
      final blackAfter = (await repo.findPlayerById(2))!;
      expect(whiteAfter.gamesPlayed, expected['white_games_after']);
      expect(whiteAfter.kFactor, expected['white_next_k']);
      expect(blackAfter.gamesPlayed, expected['black_games_after']);
      expect(blackAfter.kFactor, 20);
    });

    test('AC-4 / FX-4b: self-match rejected at domain layer with zero DB mutation', () async {
      final fx = _loadFixture('FX-4b');
      final input = fx['input'] as Map<String, dynamic>;

      final repo = InMemoryEloRepository();
      final service = EloClubService(repo, clock: fixedClock);
      final player = await service.addPlayer('Andi');

      await expectLater(
        () => service.recordMatch(
          whitePlayerId: player.id,
          blackPlayerId: player.id,
          result: MatchResult.fromCode(input['result'] as String),
        ),
        throwsA(isA<SelfMatchException>()),
      );

      expect((await repo.listMatches()).length, 0);
      final after = (await repo.findPlayerById(player.id))!;
      expect(after.rating, 1200);
      expect(after.gamesPlayed, 0);
    });

    test('AC-5 / FX-5: standings sort by rating DESC, games_played DESC, name ASC', () async {
      final fx = _loadFixture('FX-5');
      final inputPlayers = (fx['input']['players'] as List).cast<Map<String, dynamic>>();
      final expectedOrder = (fx['expected']['ordered_names'] as List).cast<String>();

      final repo = InMemoryEloRepository();
      var id = 1;
      for (final p in inputPlayers) {
        repo.seedPlayer(Player(
          id: id++,
          name: p['name'] as String,
          rating: p['rating'] as int,
          gamesPlayed: p['games_played'] as int,
          createdAt: fixedClock(),
        ));
      }

      final service = EloClubService(repo, clock: fixedClock);
      final standings = await service.getStandings();
      expect(standings.map((p) => p.name).toList(), expectedOrder);
    });

    test('AC-6 / FX-6: player detail history and bonus chart points match deltas', () async {
      final fx = _loadFixture('FX-6');
      final expectedPoints = (fx['expected']['chart_points'] as List).cast<int>();

      final repo = InMemoryEloRepository();
      final service = EloClubService(repo, clock: fixedClock);

      final andi = await service.addPlayer('Andi');
      final budi = await service.addPlayer('Budi');

      // Match 1: 1200 vs 1200, Andi wins -> Andi 1220 (+20)
      await service.recordMatch(
        whitePlayerId: andi.id,
        blackPlayerId: budi.id,
        result: MatchResult.whiteWin,
      );

      // Seed Candra at 1020? Easier: use 1220 vs 1220 draw or 1220 vs 1020 draw -> -10
      // Let's seed opponent at 1020 so Andi (1220) drawing gives exact -10 delta -> 1210!
      repo.seedPlayer(Player(
        id: 99,
        name: 'Opponent1020',
        rating: 1020,
        gamesPlayed: 0,
        createdAt: fixedClock(),
      ));
      await service.recordMatch(
        whitePlayerId: andi.id,
        blackPlayerId: 99,
        result: MatchResult.draw,
      );

      final history = await service.getPlayerHistory(andi.id);
      final chartPoints = await service.getPlayerChartPoints(andi.id);

      expect(history.length, fx['expected']['history_count']);
      expect(history[0].ratingBefore, 1200);
      expect(history[0].ratingAfter, 1220);
      expect(history[0].delta, 20);
      expect(history[1].ratingBefore, 1220);
      expect(history[1].ratingAfter, 1210);
      expect(history[1].delta, -10);
      expect(chartPoints, expectedPoints);
    });
  });

  group('Edge Cases', () {
    test('Dart num.round() half away from zero for .5', () {
      expect(
        EloCalculator.newRating(
          oldRating: 1200,
          kFactor: 1,
          actualScore: 1.0,
          expected: 0.5,
        ),
        1201,
      );
      // 1200 + 1 * (0.0 - 0.5) = 1199.5 -> 1200 with Dart num.round() on R_old + delta
      expect(
        EloCalculator.newRating(
          oldRating: 1200,
          kFactor: 1,
          actualScore: 0.0,
          expected: 0.5,
        ),
        1200,
      );
    });

    test('Rejects empty and duplicate player names (case-insensitive)', () async {
      final repo = InMemoryEloRepository();
      final service = EloClubService(repo, clock: fixedClock);

      await expectLater(
        () => service.addPlayer('   '),
        throwsA(isA<InvalidPlayerNameException>()),
      );

      await service.addPlayer('Andi');
      await expectLater(
        () => service.addPlayer('andi'),
        throwsA(isA<InvalidPlayerNameException>()),
      );
    });

    test('Preview match returns same EloCalculation without mutating repository', () async {
      final repo = InMemoryEloRepository();
      final service = EloClubService(repo, clock: fixedClock);

      final a = await service.addPlayer('Andi');
      final b = await service.addPlayer('Budi');

      final preview = await service.previewMatch(
        whitePlayerId: a.id,
        blackPlayerId: b.id,
        result: MatchResult.whiteWin,
      );

      expect(preview.whiteRatingAfter, 1220);
      expect(preview.whiteDelta, 20);
      expect(preview.blackRatingAfter, 1180);
      expect(preview.blackDelta, -20);
      expect((await repo.listMatches()).length, 0);
      expect((await repo.findPlayerById(a.id))!.rating, 1200);
    });
  });
}
