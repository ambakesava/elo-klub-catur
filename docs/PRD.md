# PRD: Rating Elo Klub Catur (Cut 2026-12-11 - APPROVED)

## Ringkasan
Aplikasi Android Flutter offline-first untuk klub catur mencatat pertandingan dan menghitung rating pemain otomatis menggunakan sistem Elo.

## Target Pengguna
Admin dan anggota klub catur lokal yang butuh pencatatan cepat tanpa login atau koneksi internet.

## Aturan Bisnis (Terkunci)
- Rating awal setiap pemain baru: `1200` (`games_played = 0`).
- Skor harapan: `E_A = 1 / (1 + 10^((R_B - R_A) / 400))`, dihitung serentak dari rating sebelum pertandingan.
- Rating baru: `round(R_lama + K * (hasil - E))` menggunakan `Dart num.round()` (half away from zero). Hasil: menang `1.0`, remis `0.5`, kalah `0.0`.
- K-Factor: `K = 40` jika jumlah pertandingan **sebelum** laga `< 30` (`0..29`), `K = 20` jika `>= 30`.
- Validasi self-match: pemain tidak boleh melawan dirinya sendiri (UI disable pemain yang sama + validasi domain/service tetap menolak self-match).
- Pertandingan bersifat **append-only** (tidak ada edit/hapus di v1).
- Tie-breaker klasemen (jika rating sama): jumlah pertandingan lebih banyak, lalu nama pemain A-Z.

## Daftar Layar (4 Layar Utama)
1. `standings` - **Klasemen**: daftar peringkat berdasarkan rating terbaru, badge rank, rating, jumlah laga, dan akses cepat ke detail pemain.
2. `record-match` - **Catat Pertandingan**: pilih Pemain Putih, Pemain Hitam (disable pemain terpilih di Putih), pilih hasil (Putih Menang / Remis / Hitam Menang), preview delta Elo sebelum simpan, tombol Simpan.
3. `players` - **Data Pemain**: daftar semua pemain + form/sheet tambah pemain baru (rating awal 1200).
4. `player-detail` - **Detail & Grafik Pemain**: rating saat ini, statistik W/D/L, K-Factor aktif, grafik perubahan rating (Bonus), dan daftar riwayat pertandingan beserta delta rating.

## Alur Pengguna Utama (Target E2E Maestro)
1. Tambah 2 pemain baru -> tampil dengan rating 1200 (`AC-1`).
2. Catat laga `1200 vs 1200`, Putih menang -> `1220` & `1180` (`AC-2`).
3. Catat laga `1400 vs 1200`, remis -> `1390` & `1210` (`AC-3`).
4. Validasi K-Factor `< 30` vs `>= 30` dan penolakan self-match (`AC-4`).
5. Verifikasi urutan klasemen dan tie-breaker (`AC-5`).
6. Buka detail pemain -> verifikasi riwayat delta rating & grafik tren (`AC-6`).

## Model Data Lokal (SQLite / `sqflite`)
- `players(id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, rating INTEGER NOT NULL DEFAULT 1200, games_played INTEGER NOT NULL DEFAULT 0, wins INTEGER NOT NULL DEFAULT 0, draws INTEGER NOT NULL DEFAULT 0, losses INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL)`
- `matches(id INTEGER PRIMARY KEY, white_player_id INTEGER NOT NULL, black_player_id INTEGER NOT NULL, result TEXT NOT NULL, white_rating_before INTEGER NOT NULL, white_rating_after INTEGER NOT NULL, black_rating_before INTEGER NOT NULL, black_rating_after INTEGER NOT NULL, white_k INTEGER NOT NULL, black_k INTEGER NOT NULL, played_at TEXT NOT NULL)`
- `rating_history(id INTEGER PRIMARY KEY, player_id INTEGER NOT NULL, match_id INTEGER, rating_before INTEGER NOT NULL, rating_after INTEGER NOT NULL, delta INTEGER NOT NULL, recorded_at TEXT NOT NULL)`

## Non-Goals (Out of Scope v1)
- Login, autentikasi, cloud sync / Supabase.
- Edit atau hapus pertandingan dengan hitung ulang histori.
- Turnamen Swiss/Round-Robin dan import/export PGN.
