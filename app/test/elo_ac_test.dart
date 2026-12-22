import 'dart:io';
import 'package:elo_klub_catur/data/chess_database.dart';
import 'package:elo_klub_catur/domain/elo_service.dart';
import 'package:elo_klub_catur/domain/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory tmpDir;
  late String dbPath;

  setUp(() async {
    tmpDir = await Directory.systemTemp.createTemp('elo_klub_catur_test_');
    dbPath = '${tmpDir.path}/test.db';
  });

  tearDown(() async {
    if (await tmpDir.exists()) {
      await tmpDir.delete(recursive: true);
    }
  });

  test('FX-1 (AC-1): New player starts at 1200, 0 games, K=40, persists across cold restart', () async {
    final db1 = ChessDatabase(customPath: dbPath);
    final created = await db1.addPlayer('Andi');
    expect(created.rating, 1200);
    expect(created.gamesPlayed, 0);
    expect(created.kFactor, 40);
    await db1.close();

    // Simulate cold app restart
    final db2 = ChessDatabase(customPath: dbPath);
    final standings = await db2.getStandings();
    expect(standings.length, 1);
    expect(standings.first.name, 'Andi');
    expect(standings.first.rating, 1200);
    expect(standings.first.gamesPlayed, 0);
    await db2.close();
  });

  test('FX-2 (AC-2): 1200 vs 1200, White wins, K=40 -> 1220 & 1180', () async {
    final db = ChessDatabase(customPath: dbPath);
    final a = await db.addPlayer('Andi');
    final b = await db.addPlayer('Budi');
    final calc = await db.recordMatch(
      whitePlayerId: a.id,
      blackPlayerId: b.id,
      result: MatchResult.whiteWin,
    );
    expect(calc.whiteK, 40);
    expect(calc.blackK, 40);
    expect(calc.whiteAfter, 1220);
    expect(calc.whiteDelta, 20);
    expect(calc.blackAfter, 1180);
    expect(calc.blackDelta, -20);
    await db.close();
  });

  test('FX-3 (AC-3): 1400 vs 1200, draw, K=40 -> 1390 & 1210', () async {
    final db = ChessDatabase(customPath: dbPath);
    final a = await db.addPlayer('Andi', initialRating: 1400);
    final b = await db.addPlayer('Budi', initialRating: 1200);
    final calc = await db.recordMatch(
      whitePlayerId: a.id,
      blackPlayerId: b.id,
      result: MatchResult.draw,
    );
    expect(calc.whiteAfter, 1390);
    expect(calc.whiteDelta, -10);
    expect(calc.blackAfter, 1210);
    expect(calc.blackDelta, 10);
    await db.close();
  });

  test('FX-4a (AC-4): K-factor boundary 29 games -> K=40, 30 games -> K=20', () async {
    final db = ChessDatabase(customPath: dbPath);
    final candra = await db.addPlayer('Candra', initialRating: 1200, initialGamesPlayed: 29);
    final dedi = await db.addPlayer('Dedi', initialRating: 1200, initialGamesPlayed: 30);

    final calc = await db.recordMatch(
      whitePlayerId: candra.id,
      blackPlayerId: dedi.id,
      result: MatchResult.whiteWin,
    );
    expect(calc.whiteK, 40);
    expect(calc.blackK, 20);
    expect(calc.whiteAfter, 1220);
    expect(calc.blackAfter, 1190);

    final standings = await db.getStandings();
    final updatedCandra = standings.firstWhere((p) => p.id == candra.id);
    expect(updatedCandra.gamesPlayed, 30);
    expect(updatedCandra.kFactor, 20);
    await db.close();
  });

  test('FX-4b (AC-4): Self-match rejected at domain layer with zero DB mutation', () async {
    final db = ChessDatabase(customPath: dbPath);
    final andi = await db.addPlayer('Andi');
    await expectLater(
      () => db.recordMatch(
        whitePlayerId: andi.id,
        blackPlayerId: andi.id,
        result: MatchResult.whiteWin,
      ),
      throwsA(isA<SelfMatchException>()),
    );
    expect(await db.getMatchCount(), 0);
    final standings = await db.getStandings();
    expect(standings.first.rating, 1200);
    await db.close();
  });

  test('FX-5 (AC-5): Standings tie-breaker rating DESC, gamesPlayed DESC, name ASC', () async {
    final db = ChessDatabase(customPath: dbPath);
    await db.addPlayer('Dedi', initialRating: 1200, initialGamesPlayed: 2);
    await db.addPlayer('Budi', initialRating: 1200, initialGamesPlayed: 10);
    await db.addPlayer('Candra', initialRating: 1250, initialGamesPlayed: 5);
    await db.addPlayer('Andi', initialRating: 1200, initialGamesPlayed: 2);

    final standings = await db.getStandings();
    expect(standings.map((p) => p.name).toList(), ['Candra', 'Budi', 'Andi', 'Dedi']);
    await db.close();
  });

  test('FX-6 (AC-6): Player detail history & bonus chart points match deltas', () async {
    final db = ChessDatabase(customPath: dbPath);
    final a = await db.addPlayer('Andi', initialRating: 1200);
    final b = await db.addPlayer('Budi', initialRating: 1200);

    // Match 1: 1200 vs 1200, A wins -> A=1220 (+20)
    await db.recordMatch(whitePlayerId: a.id, blackPlayerId: b.id, result: MatchResult.whiteWin);
    // Match 2: 1220 vs 1180, draw -> A loses ~2 pts; verify history count & chart continuity
    await db.recordMatch(whitePlayerId: a.id, blackPlayerId: b.id, result: MatchResult.draw);

    final detail = await db.getPlayerDetail(a.id);
    expect(detail.history.length, 2);
    expect(detail.chartPoints.length, 3);
    expect(detail.chartPoints.first, 1200);
    expect(detail.chartPoints[1], 1220);
    expect(detail.chartPoints.last, detail.player.rating);
    await db.close();
  });
}
