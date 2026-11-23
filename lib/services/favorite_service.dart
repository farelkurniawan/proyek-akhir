import 'package:hive_flutter/hive_flutter.dart';
import '../../config/app_config.dart';
import '../../screens/race_hub/models/race_model.dart';

// [FUNGSI]: Service pengelolaan penyimpanan balapan favorit per user di Hive
class FavoriteService {
  // [FUNGSI]: Akses box Hive penyimpan daftar balapan favorit
  Box get _box => Hive.box(AppConfig.favoriteRacesBox);

  // [FUNGSI]: Memastikan box Hive favorit sudah terbuka sebelum diakses
  Future<void> init() async {
    if (!Hive.isBoxOpen(AppConfig.favoriteRacesBox)) {
      await Hive.openBox(AppConfig.favoriteRacesBox);
    }
  }

  // [FUNGSI]: Generator key unik relasi user dan seri balapan (userId_round_raceName)
  String _key(Race r, String userId) => '${userId}_${r.round}_${r.raceName}'; // <-- Format unik kunci data favorit per-user

  // [FUNGSI]: Memeriksa apakah balapan tertentu sudah ditandai favorit oleh user
  bool isFavorite(Race r, String userId) {
    if (userId.isEmpty) return false; // <-- Return false jika user ID kosong / belum login
    return _box.containsKey(_key(r, userId));
  }

  // [FUNGSI]: Menambah ke favorit atau menghapus dari box Hive lokal
  Future<void> toggleFavorite(Race r, String userId) async {
    if (userId.isEmpty) return;

    final k = _key(r, userId);
    final isFav = _box.containsKey(k);

    if (isFav) {
      await _box.delete(k);
    } else {
      await _box.put(k, r.toMap());
    }
  }

  // [FUNGSI]: Mengambil seluruh daftar balapan favorit milik user yang sedang login
  List<Race> getAllFavorites(String userId) {
    if (userId.isEmpty) return []; // <-- Kembalikan list kosong jika user belum login

    final userKeys = _box.keys.where((k) => k.toString().startsWith('${userId}_'));
    return userKeys.map((k) => Race.fromMap(_box.get(k) as Map)).toList();
  }
}
