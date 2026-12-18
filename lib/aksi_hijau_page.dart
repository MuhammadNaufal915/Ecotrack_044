import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'aksi_hijau_repository.dart';

class AksiHijauPage extends StatefulWidget {
  const AksiHijauPage({super.key});

  @override
  State<AksiHijauPage> createState() => _AksiHijauPageState();
}

class _AksiHijauPageState extends State<AksiHijauPage> {
  final repo = AksiHijauRepository();
  final form = GlobalKey<FormState>();
  final namaAksi = TextEditingController();
  final kategori = TextEditingController();
  final catatan = TextEditingController();
  late Future<List<AksiHijau>> items;
  int? editingId;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    items = repo.list();
  }

  @override
  void dispose() {
    namaAksi.dispose();
    kategori.dispose();
    catatan.dispose();
    super.dispose();
  }

  void refresh() {
    setState(() {
      items = repo.list();
    });
  }

  void resetForm() {
    form.currentState?.reset();
    namaAksi.clear();
    kategori.clear();
    catatan.clear();
    editingId = null;
  }

  void startEdit(AksiHijau item) {
    setState(() {
      form.currentState?.reset();
      editingId = item['id'] as int;
      namaAksi.text = item['nama_aksi'] as String;
      kategori.text = item['kategori'] as String;
      catatan.text = item['catatan'] as String;
    });
  }

  Future<void> runAction(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      final text = switch (error) {
        PostgrestException e => e.message,
        AuthException e => e.message,
        StateError e => e.message.toString(),
        _ => 'Permintaan gagal. Periksa koneksi dan coba lagi.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final id = editingId;
    final aksi = namaAksi.text.trim();
    final kat = kategori.text.trim();
    final isi = catatan.text.trim();
    await runAction(() async {
      if (id == null) {
        await repo.add(aksi, kat, isi);
      } else {
        await repo.edit(id, aksi, kat, isi);
      }
      if (!mounted) return;
      resetForm();
      refresh();
    });
  }

  Future<void> confirmDelete(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hapus aksi hijau ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await runAction(() async {
      await repo.remove(id);
      if (!mounted) return;
      if (editingId == id) resetForm();
      refresh();
    });
  }

  String? requiredText(String? value) =>
      (value ?? '').trim().isEmpty ? 'Wajib diisi' : null;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('EcoTrack SDG13 - 044'),
      actions: [
        IconButton(
          tooltip: 'Muat ulang',
          icon: const Icon(Icons.refresh),
          onPressed: busy ? null : refresh,
        ),
        TextButton(
          onPressed: busy
              ? null
              : () => runAction(() => Supabase.instance.client.auth.signOut()),
          child: const Text('Keluar'),
        ),
      ],
    ),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Form(key: form, child: Column(children: [
        Text(editingId == null ? 'Tambah aksi hijau' : 'Edit aksi hijau'),
        TextFormField(
          controller: namaAksi,
          enabled: !busy,
          maxLength: 100,
          validator: requiredText,
          decoration: const InputDecoration(labelText: 'Nama aksi'),
        ),
        TextFormField(
          controller: kategori,
          enabled: !busy,
          maxLength: 50,
          validator: requiredText,
          decoration: const InputDecoration(
            labelText: 'Kategori',
            hintText: 'Contoh: Hemat Energi, Transportasi Hijau',
          ),
        ),
        TextFormField(
          controller: catatan,
          enabled: !busy,
          maxLength: 2000,
          maxLines: 3,
          validator: requiredText,
          decoration: const InputDecoration(labelText: 'Catatan'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(busy ? 'Memproses...' : 'Simpan'),
        ),
        if (editingId != null)
          TextButton(
            onPressed: busy ? null : () => setState(resetForm),
            child: const Text('Batal edit'),
          ),
      ])),
      const Divider(),
      FutureBuilder<List<AksiHijau>>(
        future: items,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return const Text('Gagal memuat. Tekan ikon Muat ulang.');
          }
          final rows = snap.data ?? <AksiHijau>[];
          if (rows.isEmpty) return const Text('Belum ada aksi hijau.');
          return Column(
            children: rows.map((item) => ExpansionTile(
              title: Text(item['nama_aksi'] as String),
              subtitle: Text('${item['kategori']} • ${item['tanggal']}'),
              children: [
                ListTile(title: Text(item['catatan'] as String)),
                Wrap(children: [
                  TextButton(
                    onPressed: busy ? null : () => startEdit(item),
                    child: const Text('Edit'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => confirmDelete(item['id'] as int),
                    child: const Text('Hapus'),
                  ),
                ]),
              ],
            )).toList(),
          );
        },
      ),
    ]),
  );
}
