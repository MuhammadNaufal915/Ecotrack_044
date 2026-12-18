import 'package:supabase_flutter/supabase_flutter.dart';

typedef AksiHijau = Map<String, dynamic>;

class AksiHijauRepository {
  final _db = Supabase.instance.client;

  Future<List<AksiHijau>> list() async {
    return await _db.from('aksi_hijau')
        .select('id, nama_aksi, kategori, catatan, tanggal')
        .order('created_at', ascending: false)
        .order('id', ascending: false);
  }

  Future<void> add(String namaAksi, String kategori, String catatan) async {
    final now = DateTime.now();
    final year = now.year.toString().padLeft(4, '0');
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    await _db.from('aksi_hijau').insert({
      'nama_aksi': namaAksi,
      'kategori': kategori,
      'catatan': catatan,
      'tanggal': '$year-$month-$day',
    });
  }

  Future<void> edit(
    int id,
    String namaAksi,
    String kategori,
    String catatan,
  ) async {
    final result = await _db.from('aksi_hijau')
        .update({
          'nama_aksi': namaAksi,
          'kategori': kategori,
          'catatan': catatan,
        })
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (result == null) throw StateError('Aksi hijau tidak dapat diubah.');
  }

  Future<void> remove(int id) async {
    final result = await _db.from('aksi_hijau')
        .delete()
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (result == null) throw StateError('Aksi hijau tidak dapat dihapus.');
  }
}
