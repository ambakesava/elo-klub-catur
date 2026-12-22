# Brief: Rating Elo Klub Catur

- **Nama App:** Rating Elo Klub Catur
- **Slug:** `elo-klub-catur`
- **Platform:** Android (Flutter stable, Riverpod, go_router)
- **Penyimpanan:** Lokal offline di perangkat (SQLite / `sqflite`), tanpa login (disetujui user 2026-12-11: "lokal aja gas").
- **Target Pengguna:** Anggota dan admin klub catur untuk mencatat pertandingan dan memantau rating Elo.
- **Fitur Inti (v1):**
  1. Data pemain dan rating (awal 1200, 0 pertandingan).
  2. Catat pertandingan (Pemain Putih, Pemain Hitam, Hasil: Menang Putih / Remis / Menang Hitam) + blokir self-match.
  3. Update rating Elo otomatis (`K=40` untuk `< 30` laga sebelum match, `K=20` untuk `>= 30` laga, pembulatan `Dart num.round()` serentak).
  4. Klasemen urut rating tertinggi (tie-breaker: jumlah laga terbanyak, lalu nama A-Z).
  5. Riwayat rating per pemain + **Bonus** grafik perubahan rating per pemain.
- **Asumsi:** Pertandingan bersifat append-only (tidak ada edit/hapus histori di v1).
