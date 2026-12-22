# Rating Elo Klub Catur — Locked Single Source of Truth (Cut 2026-12-11)

- **Figma File:** https://www.figma.com/design/SH0ICHyxK819mNoOpWlli8
- **Target:** Android Flutter (Material 3, `390x844` logical dp reference, portrait)
- **Storage:** Lokal offline (`sqflite`), permanen (tidak bisa diedit/hapus di v1), tanpa login.
- **Status:** Locked post-@Critiquito review.

## 1. Locked Design Tokens (`ChessElo Tokens`)

| Token | Value | Flutter Mapping | Notes |
|---|---|---|---|
| `color/bg/canvas` | `#F8F9FA` | `Color(0xFFF8F9FA)` | Scaffold background |
| `color/bg/surface` | `#FFFFFF` | `Color(0xFFFFFFFF)` | Cards, AppBar, BottomNav |
| `color/bg/subtle` | `#F1F5F9` | `Color(0xFFF1F5F9)` | Input fill, neutral rank badge |
| `color/brand/primary` | `#15803D` | `Color(0xFF15803D)` | Locked primary (emerald chess) |
| `color/brand/soft` | `#DCFCE7` | `Color(0xFFDCFCE7)` | Active pill, K-factor chip, avatar bg |
| `color/text/primary` | `#111827` | `Color(0xFF111827)` | Headings & primary body |
| `color/text/secondary` | `#6B7280` | `Color(0xFF6B7280)` | Subtitles & metadata |
| `color/border/default` | `#E5E7EB` | `Color(0xFFE5E7EB)` | `1dp` card & input border |
| `color/status/gain` | `#15803D` | `Color(0xFF15803D)` | Positive delta (on `#DCFCE7` >= 4.5:1) |
| `color/status/loss` | `#B91C1C` | `Color(0xFFB91C1C)` | Negative delta (on `#FEE2E2` >= 4.5:1) |
| `space/sm` / `md` / `lg` | `8 / 12 / 16 dp` | EdgeInsets & SizedBox gaps | |
| `radius/md` / `lg` / `pill` | `12 / 16 / 999 dp` | `BorderRadius.circular(...)` | |
| Font | `Inter` (Regular, Medium, SemiBold, Bold) | `google_fonts` / bundled `Inter` | Tabular figures for Elo |

## 2. Locked Navigation & Reusable Components
- **BottomNav (3 tabs, locked order):**
  1. `Klasemen` (`/standings`) — `Icons.emoji_events_outlined` / `Icons.emoji_events`
  2. `Catat Laga` (`/record-match`) — `Icons.add_circle_outline` / `Icons.add_circle` (tengah, paling nyaman untuk jempol)
  3. `Pemain` (`/players`) — `Icons.people_outline` / `Icons.people`
- **Row affordance:** `LeaderboardRow` (`1:23`) dan `PlayerRow` (`1:33`) wajib menyertakan trailing chevron halus (`Icons.chevron_right`, `18dp`, `#9CA3AF`) untuk menandakan row bisa di-tap ke Detail Pemain.
- **No duplicate CTA on `Pemain`:** Gunakan form tambah inline + search bar saja (tanpa tombol `+ Pemain` ganda di AppBar).

## 3. Copy & Screen Rules (Post-Critique)
1. **`01 Klasemen` (`1:49`) — AC-5:**
   - Subtitle AppBar: `"Urut rating tertinggi · Tersimpan lokal"` (tanpa jargon SQLite).
   - Tie-breaker: rating tertinggi -> jumlah pertandingan terbanyak -> nama A-Z.
2. **`02 Pemain & Tambah` (`1:135`) — AC-1:**
   - Form inline `Tambah Pemain Baru` (nama + info `"Rating awal otomatis: 1200 · K=40 (<30 laga)"` + CTA `+ Simpan Pemain`), search bar, daftar `PlayerRow` + trailing chevron.
3. **`03 Catat Pertandingan` (`1:199`) — AC-2, AC-3, AC-4:**
   - Subtitle AppBar: `"Permanen, tidak bisa diubah · Update Elo otomatis"`.
   - Pemain Putih otomatis dinonaktifkan di dropdown Hitam + domain validation wajib menolak self-match.
   - Live Elo Preview Card sebelum simpan (`old -> new (delta)`).
4. **`04 Detail & Grafik Pemain` (`1:250`) — AC-6:**
   - `HeroRatingCard` + `RatingChartCard` (Bonus): wajib menampilkan **label sumbu Y** (min, tengah, max), **label sumbu X** (`Awal`..`Laga N`), dan **tap tooltip** pada tiap titik (menampilkan nomor laga, lawan, rating baru, delta) agar bisa diverifikasi QA.
   - Daftar `HistoryMatchRow` terbaru di atas.
