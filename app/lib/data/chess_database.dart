import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../domain/elo_service.dart';
import '../domain/models.dart';

class ChessDatabase {
  ChessDatabase({this.customPath});

  final String? customPath;
  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dbPath = customPath ?? p.join(await getDatabasesPath(), 'elo_klub_catur.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE players (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE COLLATE NOCASE,
            rating INTEGER NOT NULL DEFAULT 1200,
            games_played INTEGER NOT NULL DEFAULT 0,
            wins INTEGER NOT NULL DEFAULT 0,
            draws INTEGER NOT NULL DEFAULT 0,
            losses INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE matches (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            white_player_id INTEGER NOT NULL,
            black_player_id INTEGER NOT NULL,
            result TEXT NOT NULL,
            white_rating_before INTEGER NOT NULL,
            white_rating_after INTEGER NOT NULL,
            black_rating_before INTEGER NOT NULL,
            black_rating_after INTEGER NOT NULL,
            white_k INTEGER NOT NULL,
            black_k INTEGER NOT NULL,
            played_at TEXT NOT NULL,
            FOREIGN KEY (white_player_id) REFERENCES players(id),
            FOREIGN KEY (black_player_id) REFERENCES players(id)
          )
        ''');
        await db.execute('''
          CREATE TABLE rating_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            player_id INTEGER NOT NULL,
            match_id INTEGER,
            rating_before INTEGER NOT NULL,
            rating_after INTEGER NOT NULL,
            delta INTEGER NOT NULL,
            recorded_at TEXT NOT NULL,
            FOREIGN KEY (player_id) REFERENCES players(id),
            FOREIGN KEY (match_id) REFERENCES matches(id)
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }

  Future<Player> addPlayer(
    String rawName, {
    int initialRating = EloService.initialRating,
    int initialGamesPlayed = 0,
  }) async {
    final name = rawName.trim();
    if (name.isEmpty) {
      throw ArgumentError('Nama pemain wajib diisi');
    }
    final db = await database;
    final now = DateTime.now().toIso8601String();
    final id = await db.insert('players', {
      'name': name,
      'rating': initialRating,
      'games_played': initialGamesPlayed,
      'wins': 0,
      'draws': 0,
      'losses': 0,
      'created_at': now,
    });
    return Player(
      id: id,
      name: name,
      rating: initialRating,
      gamesPlayed: initialGamesPlayed,
      wins: 0,
      draws: 0,
      losses: 0,
      createdAt: DateTime.parse(now),
    );
  }

  Future<List<Player>> getStandings() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT p.*,
        (SELECT rh.delta FROM rating_history rh
         WHERE rh.player_id = p.id
         ORDER BY rh.id DESC LIMIT 1) AS last_delta
      FROM players p
    ''');
    final players = rows.map((r) => Player.fromMap(r)).toList();
    return EloService.sortStandings(players);
  }

  Future<int> getMatchCount() async {
    final db = await database;
    final res = await db.rawQuery('SELECT COUNT(*) AS cnt FROM matches');
    return (res.first['cnt'] as int?) ?? 0;
  }

  Future<EloCalculation> recordMatch({
    required int whitePlayerId,
    required int blackPlayerId,
    required MatchResult result,
  }) async {
    if (whitePlayerId == blackPlayerId) {
      throw const SelfMatchException();
    }
    final db = await database;
    return db.transaction((txn) async {
      final whiteRows = await txn.query('players', where: 'id = ?', whereArgs: [whitePlayerId]);
      final blackRows = await txn.query('players', where: 'id = ?', whereArgs: [blackPlayerId]);
      if (whiteRows.isEmpty || blackRows.isEmpty) {
        throw StateError('Pemain tidak ditemukan');
      }
      final white = Player.fromMap(whiteRows.first);
      final black = Player.fromMap(blackRows.first);

      final calc = EloService.calculateMatch(
        whiteId: white.id,
        whiteRating: white.rating,
        whiteGamesPlayed: white.gamesPlayed,
        blackId: black.id,
        blackRating: black.rating,
        blackGamesPlayed: black.gamesPlayed,
        result: result,
      );

      final now = DateTime.now().toIso8601String();
      final matchId = await txn.insert('matches', {
        'white_player_id': white.id,
        'black_player_id': black.id,
        'result': result.code,
        'white_rating_before': calc.whiteBefore,
        'white_rating_after': calc.whiteAfter,
        'black_rating_before': calc.blackBefore,
        'black_rating_after': calc.blackAfter,
        'white_k': calc.whiteK,
        'black_k': calc.blackK,
        'played_at': now,
      });

      await txn.update(
        'players',
        {
          'rating': calc.whiteAfter,
          'games_played': white.gamesPlayed + 1,
          'wins': white.wins + (result == MatchResult.whiteWin ? 1 : 0),
          'draws': white.draws + (result == MatchResult.draw ? 1 : 0),
          'losses': white.losses + (result == MatchResult.blackWin ? 1 : 0),
        },
        where: 'id = ?',
        whereArgs: [white.id],
      );

      await txn.update(
        'players',
        {
          'rating': calc.blackAfter,
          'games_played': black.gamesPlayed + 1,
          'wins': black.wins + (result == MatchResult.blackWin ? 1 : 0),
          'draws': black.draws + (result == MatchResult.draw ? 1 : 0),
          'losses': black.losses + (result == MatchResult.whiteWin ? 1 : 0),
        },
        where: 'id = ?',
        whereArgs: [black.id],
      );

      await txn.insert('rating_history', {
        'player_id': white.id,
        'match_id': matchId,
        'rating_before': calc.whiteBefore,
        'rating_after': calc.whiteAfter,
        'delta': calc.whiteDelta,
        'recorded_at': now,
      });

      await txn.insert('rating_history', {
        'player_id': black.id,
        'match_id': matchId,
        'rating_before': calc.blackBefore,
        'rating_after': calc.blackAfter,
        'delta': calc.blackDelta,
        'recorded_at': now,
      });

      return calc;
    });
  }

  Future<PlayerDetailData> getPlayerDetail(int playerId) async {
    final standings = await getStandings();
    final idx = standings.indexWhere((p) => p.id == playerId);
    if (idx < 0) throw StateError('Pemain tidak ditemukan');
    final player = standings[idx];

    final db = await database;
    final rows = await db.rawQuery('''
      SELECT rh.*, m.white_player_id, m.black_player_id, m.result,
             m.white_rating_before, m.black_rating_before,
             wp.name AS white_name, bp.name AS black_name
      FROM rating_history rh
      LEFT JOIN matches m ON m.id = rh.match_id
      LEFT JOIN players wp ON wp.id = m.white_player_id
      LEFT JOIN players bp ON bp.id = m.black_player_id
      WHERE rh.player_id = ?
      ORDER BY rh.id ASC
    ''', [playerId]);

    final chronological = <RatingHistoryEntry>[];
    final points = <int>[
      rows.isNotEmpty
          ? rows.first['rating_before'] as int
          : player.rating,
    ];

    for (final r in rows) {
      final isWhite = r['white_player_id'] == playerId;
      final entry = RatingHistoryEntry(
        id: r['id'] as int,
        playerId: r['player_id'] as int,
        matchId: r['match_id'] as int?,
        ratingBefore: r['rating_before'] as int,
        ratingAfter: r['rating_after'] as int,
        delta: r['delta'] as int,
        recordedAt: DateTime.parse(r['recorded_at'] as String),
        opponentName: (isWhite ? r['black_name'] : r['white_name']) as String?,
        opponentRatingBefore:
            (isWhite ? r['black_rating_before'] : r['white_rating_before']) as int?,
        playedAsWhite: r['match_id'] != null ? isWhite : null,
        result: r['result'] != null ? MatchResult.fromCode(r['result'] as String) : null,
      );
      chronological.add(entry);
      points.add(entry.ratingAfter);
    }

    return PlayerDetailData(
      player: player,
      rank: idx + 1,
      history: chronological.reversed.toList(),
      chartPoints: points,
    );
  }
}
