import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import '../../services/favorite_service.dart';
import '../../services/auth_service.dart';
import '../race_hub/models/race_model.dart';
import '../race_hub/race_detail_screen.dart';

class FavoriteScreen extends StatefulWidget {
  const FavoriteScreen({super.key});

  @override
  State<FavoriteScreen> createState() => _FavoriteScreenState();
}

class _FavoriteScreenState extends State<FavoriteScreen> {
  // [FUNGSI]: Inisialisasi service favorit Hive dan autentikasi user
  final FavoriteService _fav = FavoriteService();
  final AuthService _auth = AuthService();
  List<Race> _favorites = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // [FUNGSI]: Mengambil daftar balapan yang telah ditandai favorit oleh user
    _loadFavorites();
  }

  // [FUNGSI]: Memuat daftar seluruh balapan favorit milik user dari local storage Hive
  Future<void> _loadFavorites() async {
    await _fav.init();

    final user = await _auth.getCurrentUser();
    final userId = user['user_id'] ?? '';

    final data = _fav.getAllFavorites(userId);

    if (!mounted) return;
    setState(() {
      _favorites = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // [UI]: Scaffold layar daftar balapan favorit dengan latar off-white
    return Scaffold(
      backgroundColor: AppConfig.offWhite,
      // [UI]: AppBar dengan judul Balapan Favorit font tebal
      appBar: AppBar(
        backgroundColor: AppConfig.offWhite,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppConfig.blackText),
        title: const Text(
          'Balapan Favorit', 
          style: TextStyle(
            color: AppConfig.blackText, 
            fontWeight: AppConfig.weightBlack
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppConfig.papayaOrange),
            )
          : _favorites.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada balapan favorit.', 
                    style: TextStyle(color: AppConfig.greyText),
                  ),
                )
              // [UI]: ListView daftar kartu balapan favorit
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _favorites.length,
                  itemBuilder: (context, index) {
                    final race = _favorites[index];
                    // [UI]: Container item balapan favorit dengan border halus
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppConfig.radiusMedium), // <-- Radius sudut kartu balapan favorit
                        border: Border.all(color: AppConfig.borderGrey),
                      ),
                      child: Material(
                        color: AppConfig.pureWhite,
                        borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: const Icon(
                            Icons.flag, 
                            color: AppConfig.papayaOrange, // <-- Warna ikon bendera balapan
                          ),
                          title: Text(
                            race.raceName, 
                            style: const TextStyle(
                              color: AppConfig.blackText,
                              fontWeight: AppConfig.weightBold,
                            ),
                          ),
                          subtitle: Text(
                            race.circuitName, 
                            style: const TextStyle(
                              color: AppConfig.greyText,
                              fontSize: 12,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right, 
                            color: AppConfig.greyText,
                          ),
                          // [FUNGSI]: Navigasi ke halaman detail teknis sirkuit terpilih
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RaceDetailScreen(race: race),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
