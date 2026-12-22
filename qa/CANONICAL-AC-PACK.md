# Canonical AC Pack: Aplikasi Rating Elo Klub Catur

- **Cut:** `2026-12-11` (APPROVED, offline-first local SQLite / `sqflite`, no login)
- **Source of truth:** `docs/PRD.md` + PM bot binding cut `2026-12-11`
- **Owner:** QA bot (AC fail-gate)
- **Status contract:** `STATUS: PASS | FAIL | BLOCKED` (no soft-pass; Eng CI CLEAN != AC PASS)
- **Unlock order:** `AC-1` -> `AC-2, AC-3, AC-4` -> `AC-5` -> `AC-6`

## Rules Locked in Cut 2026-12-11
1. Initial rating = `1200`, `games_played = 0`.
2. Expected score: `E_A = 1 / (1 + 10^((R_B - R_A) / 400))`, computed simultaneously from pre-match ratings.
3. New rating: `round(R_old + K * (score - E))` using Dart `num.round()` (half away from zero). Scores: win `1.0`, draw `0.5`, loss `0.0`.
4. K-Factor: `K = 40` when pre-match `games_played < 30` (`0..29`); `K = 20` when pre-match `games_played >= 30`.
5. Self-match (`white_player_id == black_player_id`): rejected at domain/service layer AND prevented in UI dropdown.
6. Matches are append-only (no edit/delete in v1).
7. Standings tie-breaker (same rating): higher `games_played`, then player `name` A-Z.
8. Local persistence: all players, matches, and rating history survive a cold app restart.

## Acceptance Criteria

| AC ID | Name | Severity | Steps | Expected Result | Required Proof |
|---|---|---|---|---|---|
| AC-1 | Pemain & Rating Awal + Persistensi | BLOCK | Add new player (`FX-1`). Verify UI. Cold-restart app and reopen `players` / `standings`. | Player saved in SQLite with `rating = 1200`, `games_played = 0`, `K = 40`, and still present after cold restart. | Screenshot before & after restart + unit/integration test |
| AC-2 | Elo Equal Rating | BLOCK | Record match `FX-2`: `A(1200, 0 games)` vs `B(1200, 0 games)`, White (A) wins. | `A = 1220 (+20)`, `B = 1180 (-20)`. Persists after restart. | Fixture `FX-2` unit test + Maestro screenshot |
| AC-3 | Elo Unequal Rating, Remis | BLOCK | Record match `FX-3`: `A(1400, 0 games)` vs `B(1200, 0 games)`, draw (`0.5`). | `A = 1390 (-10)`, `B = 1210 (+10)` using Dart `num.round()`. Persists after restart. | Fixture `FX-3` unit test + Maestro screenshot |
| AC-4 | K-Factor Threshold & Self-Match | BLOCK | Run `FX-4a` (`A` at 29 games vs `B` at 30 games, White wins; then `A` at 30 games) and `FX-4b` (same player White & Black). | In `FX-4a`: `A` uses `K=40` (`1200->1220`), `B` uses `K=20` (`1200->1190`); next match `A` uses `K=20`. In `FX-4b`: domain/service rejects self-match with no DB mutation; UI prevents picking same player. | Fixture `FX-4a` & `FX-4b` unit tests + UI screenshot |
| AC-5 | Klasemen & Tie-Breaker | BLOCK | Load `FX-5` players and record a match that changes rank. Open `standings`. | Immediate re-sort by `rating DESC, games_played DESC, name ASC` (`C -> B -> A -> D`). Matches persist after restart. | Fixture `FX-5` unit test + Maestro screenshot |
| AC-6 | Riwayat & Grafik Bonus | BLOCK | Open `player-detail` after `FX-6` match sequence (`1200 -> 1220 -> 1210`). | History list shows every match with exact `rating_before`, `rating_after`, `delta`; bonus trend chart renders matching points `[1200, 1220, 1210]` (non-empty). | Fixture `FX-6` test + Maestro screenshot of `player-detail` |
