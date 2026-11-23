import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import '../../services/f1_api_service.dart';
import '../../services/favorite_service.dart';
import '../../services/notification_service.dart';
import '../../services/auth_service.dart'; 
import 'models/race_model.dart';
import 'widgets/race_card.dart';
import 'widgets/driver_profile_card.dart';
import 'widgets/time_zone_selector.dart';

class RaceHubScreen extends StatefulWidget {
  const RaceHubScreen({super.key});

  @override
  State<RaceHubScreen> createState() => _RaceHubScreenState();
}

class _RaceHubScreenState extends State<RaceHubScreen> {
  // [FUNGSI]: Inisialisasi API F1, service favorit, autentikasi, dan controller search
  final F1ApiService _api = F1ApiService();
  final FavoriteService _fav = FavoriteService();
  final AuthService _auth = AuthService();
  final TextEditingController _searchCtrl = TextEditingController();

  List<Race> _allRaces = [];
  List<Race> _filtered = [];
  bool _loading = true;
  String? _error;

  String _selectedZone = 'WIB'; // <-- Default pilihan zona waktu awal
  String _searchQuery = '';
  String _regionFilter = 'Semua'; // <-- Default opsi filter wilayah benua
  bool _showFavOnly = false; // <-- Ubah ke true jika ingin default hanya menampilkan favorit

  String _userId = '';

  @override
  void initState() {
    super.initState();
    // [FUNGSI]: Inisialisasi awal database lokal, notifikasi, user ID, dan memuat data balapan
    _init();
  }

  // [FUNGSI]: Menyiapkan service dependensi dan mengambil session user saat ini
  Future<void> _init() async {
    await _fav.init();
    await NotificationService.init();

    final user = await _auth.getCurrentUser();
    if (mounted) {
      setState(() => _userId = user['user_id'] ?? '');
    }

    await _loadRaces();
  }

  // [FUNGSI]: Mengambil jadwal balapan musim aktif dari F1 API dan simpan ke state
  Future<void> _loadRaces() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final races = await _api.fetchCurrentSeasonRaces();
      setState(() {
        _allRaces = races;
        _loading = false;
      });
      _applyFilters();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  // [FUNGSI]: Filter balapan berdasarkan keyword search, region benua, dan favorit user
  void _applyFilters() {
    List<Race> list = List.from(_allRaces);

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((r) {
        return r.raceName.toLowerCase().contains(q) ||
            r.circuitName.toLowerCase().contains(q) ||
            r.country.toLowerCase().contains(q) ||
            r.locality.toLowerCase().contains(q);
      }).toList();
    }

    if (_regionFilter != 'Semua') {
      list = list.where((r) => _regionOf(r.country) == _regionFilter).toList();
    }

    if (_showFavOnly) {
      list = list.where((r) => _fav.isFavorite(r, _userId)).toList();
    }

    setState(() => _filtered = list);
  }

  // [FUNGSI]: Memetakan nama negara tuan rumah sirkuit ke dalam kategori region benua
  String _regionOf(String country) {
    const asia = [
      'Bahrain', 'Saudi Arabia', 'Japan', 'China', 'Singapore',
      'Azerbaijan', 'Qatar', 'UAE', 'United Arab Emirates'
    ];
    const eropa = [
      'UK', 'Italy', 'Monaco', 'Spain', 'Austria', 'Belgium',
      'Hungary', 'Netherlands', 'Germany', 'France', 'Portugal',
      'United Kingdom'
    ];
    const amerika = [
      'USA', 'United States', 'Canada', 'Mexico', 'Brazil',
      'Argentina', 'United States of America'
    ];
    const afrika = ['South Africa', 'Morocco'];
    const oseania = ['Australia', 'New Zealand'];

    if (asia.contains(country)) return 'Asia';
    if (eropa.contains(country)) return 'Eropa';
    if (amerika.contains(country)) return 'Amerika';
    if (afrika.contains(country)) return 'Afrika';
    if (oseania.contains(country)) return 'Oseania';
    return 'Lainnya';
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // [UI]: Scaffold layar utama Race Hub dengan latar belakang putih bersih
    return Scaffold(
      backgroundColor: AppConfig.pureWhite,
      body: SafeArea(
        // [UI]: Refresh pull-to-refresh dengan indikator oranye papaya
        child: RefreshIndicator(
          color: AppConfig.papayaOrange,
          backgroundColor: AppConfig.pureWhite,
          onRefresh: _loadRaces,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildSearchBar()),
              SliverToBoxAdapter(child: _buildFilterRow()),
              SliverToBoxAdapter(child: _buildTimeZoneRow()),
              SliverToBoxAdapter(child: _buildDriversSection()),
              SliverToBoxAdapter(child: _buildSectionTitle()),
              ..._buildContentSlivers(),
            ],
          ),
        ),
      ),
    );
  }

  // [UI]: Input search bar melengkung dengan warna background off-white
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: TextField(
        controller: _searchCtrl,
        style: const TextStyle(color: AppConfig.blackText),
        onChanged: (v) {
          _searchQuery = v;
          _applyFilters();
        },
        decoration: InputDecoration(
          hintText: 'Cari Grand Prix, sirkuit, atau negara...',
          hintStyle:
              const TextStyle(color: AppConfig.greyText, fontSize: 13),
          prefixIcon:
              const Icon(Icons.search, color: AppConfig.papayaOrange),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: AppConfig.greyText),
                  onPressed: () {
                    _searchCtrl.clear();
                    _searchQuery = '';
                    _applyFilters();
                  },
                )
              : null,
          filled: true,
          fillColor: AppConfig.offWhite,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConfig.radiusMedium), // <-- Lengkungan border radius search bar
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // [UI]: Baris kontrol dropdown filter wilayah benua dan tombol toggle balapan favorit
  Widget _buildFilterRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppConfig.offWhite,
                borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                border: Border.all(color: AppConfig.borderGrey),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _regionFilter,
                  dropdownColor: AppConfig.pureWhite,
                  icon: const Icon(Icons.public,
                      color: AppConfig.papayaOrange, size: 18),
                  style: const TextStyle(
                       color: AppConfig.blackText, fontSize: 13),
                  isExpanded: true,
                  items: [
                    'Semua', 'Asia', 'Eropa', 'Amerika', 'Afrika', 'Oseania'
                  ]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    setState(() => _regionFilter = v ?? 'Semua');
                    _applyFilters();
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () {
              setState(() => _showFavOnly = !_showFavOnly);
              _applyFilters();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: _showFavOnly
                    ? AppConfig.papayaOrange // <-- Warna tombol favorit saat filter aktif
                    : AppConfig.offWhite,
                borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                border: Border.all(color: AppConfig.borderGrey),
              ),
              child: Row(
                children: [
                  Icon(
                    _showFavOnly ? Icons.star : Icons.star_border,
                    color: _showFavOnly
                        ? Colors.black
                        : AppConfig.papayaOrange,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Favorit',
                    style: TextStyle(
                      color: _showFavOnly
                          ? Colors.black
                          : AppConfig.blackText,
                      fontSize: 12,
                      fontWeight: AppConfig.weightSemiBold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // [UI]: Bagian seleksi zona waktu (WIB, WITA, WIT, London, dll)
  Widget _buildTimeZoneRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.access_time, color: AppConfig.papayaOrange, size: 18),
              SizedBox(width: 8),
              Text(
                'Zona Waktu',
                style: TextStyle(
                  color: AppConfig.blackText,
                  fontWeight: AppConfig.weightSemiBold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TimeZoneSelector(
            selectedZone: _selectedZone,
            onChanged: (z) => setState(() => _selectedZone = z),
          ),
        ],
      ),
    );
  }

  // [UI]: Bagian profil pembalap McLaren (kartu horizontal Lando Norris & Oscar Piastri)
  Widget _buildDriversSection() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Icon(Icons.people, color: AppConfig.papayaOrange, size: 18),
              SizedBox(width: 8),
              Text(
                'Driver McLaren',
                style: TextStyle(
                  color: AppConfig.blackText,
                  fontSize: 13,
                  fontWeight: AppConfig.weightBold,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 90, // <-- Tinggi area scroll horizontal kartu pembalap
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                DriverProfileCard(
                  name: 'Lando Norris',
                  number: '4',
                  country: 'United Kingdom',
                  points: 201,
                  position: 6,
                  imageAsset: 'assets/lando.png',
                ),
                DriverProfileCard(
                  name: 'Oscar Piastri',
                  number: '81',
                  country: 'Australia',
                  points: 138,
                  position: 7,
                  imageAsset: 'assets/oscar.png',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // [UI]: Judul section jadwal balapan dengan aksen garis vertikal oranye di sisi kiri
  Widget _buildSectionTitle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 22,
            decoration: BoxDecoration(
              color: AppConfig.papayaOrange, // <-- Warna garis aksen vertikal
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'JADWAL GRAND PRIX',
            style: TextStyle(
              color: AppConfig.blackText,
              fontSize: 15,
              fontWeight: AppConfig.weightBlack,
              letterSpacing: 1.5,
            ),
          ),
          const Spacer(),
          Text(
            '${_filtered.length} balapan',
            style: const TextStyle(color: AppConfig.greyText, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // [UI]: Sliver builder untuk daftar kartu balapan (RaceCard), loading, atau pesan error
  List<Widget> _buildContentSlivers() {
    if (_loading) {
      return const [
        SliverFillRemaining(
          child: Center(
            child: CircularProgressIndicator(color: AppConfig.papayaOrange),
          ),
        ),
      ];
    }

    if (_error != null) {
      return [SliverFillRemaining(child: _buildError())];
    }

    if (_filtered.isEmpty) {
      return [SliverFillRemaining(child: _buildEmpty())];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (_, i) => RaceCard(
              race: _filtered[i],
              timeZone: _selectedZone,
              userId: _userId,
            ),
            childCount: _filtered.length,
          ),
        ),
      ),
    ];
  }

  // [UI]: Tampilan state saat terjadi kesalahan pengambilan data dari API
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: AppConfig.error, size: 48),
            const SizedBox(height: 12),
            const Text('Gagal memuat data balapan',
                style: TextStyle(
                    color: AppConfig.blackText,
                    fontSize: 16,
                    fontWeight: AppConfig.weightBold)),
            const SizedBox(height: 6),
            Text(
              _error ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppConfig.greyText, fontSize: 12),
            ),
            const SizedBox(height: 16),
            // [UI]: Tombol coba lagi untuk memuat ulang data balapan
            ElevatedButton.icon(
              onPressed: _loadRaces,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConfig.papayaOrange, // <-- Warna tombol aksi coba lagi
                foregroundColor: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // [UI]: Tampilan state saat hasil pencarian atau filter balapan kosong
  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, color: AppConfig.greyText, size: 56),
          SizedBox(height: 12),
          Text(
            'Tidak ada balapan ditemukan',
            style: TextStyle(color: AppConfig.greyText, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
