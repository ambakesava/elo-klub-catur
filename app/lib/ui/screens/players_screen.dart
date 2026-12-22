import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../providers/club_providers.dart';

class PlayersScreen extends ConsumerStatefulWidget {
  const PlayersScreen({super.key});

  @override
  ConsumerState<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends ConsumerState<PlayersScreen> {
  final _nameCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama pemain wajib diisi');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(clubControllerProvider).addPlayer(name);
      _nameCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pemain "$name" ditambahkan (Elo 1200)')),
        );
      }
    } catch (e) {
      setState(() => _error = e.toString().contains('UNIQUE')
          ? 'Nama pemain sudah terdaftar'
          : 'Gagal menyimpan pemain: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final standingsAsync = ref.watch(standingsProvider);
    final query = _searchCtrl.text.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Data Pemain')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tambah Pemain Baru', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text(
                    'Rating awal otomatis: 1200 · K=40 (<30 laga)',
                    style: TextStyle(fontSize: 12, color: ChessTokens.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('player_name_input'),
                    controller: _nameCtrl,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: 'Masukkan nama pemain',
                      errorText: _error,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('save_player_btn'),
                      onPressed: _saving ? null : _submit,
                      icon: const Icon(Icons.person_add_alt_1, size: 18),
                      label: const Text('+ Simpan Pemain'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('search_player_input'),
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Cari pemain...',
              prefixIcon: Icon(Icons.search, size: 20),
            ),
          ),
          const SizedBox(height: 12),
          standingsAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
            error: (e, _) => Text('Error: $e'),
            data: (players) {
              final filtered = query.isEmpty
                  ? players
                  : players.where((p) => p.name.toLowerCase().contains(query)).toList();
              if (filtered.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('Belum ada pemain terdaftar.', style: TextStyle(color: ChessTokens.textSecondary)),
                    ),
                  ),
                );
              }
              return Column(
                children: filtered.map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    key: Key('player_row_${p.id}'),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.push('/players/${p.id}'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: ChessTokens.brandSoft,
                              foregroundColor: ChessTokens.brandPrimary,
                              child: Text(p.initials, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                  Text('${p.gamesPlayed} pertandingan · K=${p.kFactor}',
                                      style: const TextStyle(fontSize: 12, color: ChessTokens.textSecondary)),
                                ],
                              ),
                            ),
                            Text(
                              '${p.rating}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right, size: 18, color: ChessTokens.textSecondary),
                          ],
                        ),
                      ),
                    ),
                  ),
                )).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
