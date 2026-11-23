import 'package:flutter/material.dart';
import '../config/app_config.dart';
import 'race_hub/race_hub_screen.dart';
import 'profile/profile_screen.dart';
import 'pit_wall/pit_wall_screen.dart';
import 'pit_wall/mcl_reflex_game_widget.dart';
import 'store_vault/store_vault_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  // [FUNGSI]: Index penanda tab navigasi aktif
  int _selectedIndex = 0; // <-- Ganti index awal tab aktif (0: Race Hub, 1: Store, 2: Pit Wall, 3: Game, 4: Profile)

  // [UI]: Daftar 5 halaman utama aplikasi (Race Hub, Store Vault, Pit Wall AI, Reflex Game, Profile)
  final List<Widget> _pages = const [
    RaceHubScreen(),
    StoreVaultScreen(),
    PitWallScreen(),
    MclReflexGameWidget(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // [UI]: Struktur Scaffold dengan latar belakang putih
    return Scaffold(
      backgroundColor: AppConfig.pureWhite,
      // [UI]: Header AppBar dengan logo McLaren tanpa bayangan (flat elevation 0)
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppConfig.pureWhite,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Image.asset(
          'assets/mclaren.png',
          height: 60, // <-- Ukuran tinggi aset gambar logo McLaren di AppBar
          errorBuilder: (_, _, _) => const Text(
            'McLAREN',
            style: TextStyle(
              color: AppConfig.blackText,
              fontSize: 18,
              fontWeight: AppConfig.weightBlack,
              letterSpacing: 2,
            ),
          ),
        ),
      ),
      body: _pages[_selectedIndex],
      // [UI]: BottomNavigationBar dengan border atas dan indikator sorot oranye papaya
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppConfig.pureWhite,
          border: Border(top: BorderSide(color: AppConfig.borderGrey)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          // [FUNGSI]: Logika perpindahan tab halaman saat ikon navigasi ditekan
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
          },
          backgroundColor: AppConfig.pureWhite,
          elevation: 0,
          indicatorColor: AppConfig.papayaOrange.withValues(alpha: 0.18), // <-- Warna sorot background tab aktif
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          // [UI]: 5 item ikon dan label destinasi navigasi bawah
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.flag_outlined, color: AppConfig.greyText),
              selectedIcon: Icon(Icons.flag, color: AppConfig.papayaOrange),
              label: 'Race Hub',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.shopping_bag_outlined,
                color: AppConfig.greyText,
              ),
              selectedIcon: Icon(
                Icons.shopping_bag,
                color: AppConfig.papayaOrange,
              ),
              label: 'Store',
            ),
            NavigationDestination(
              icon: Icon(Icons.headset_mic_outlined, color: AppConfig.greyText),
              selectedIcon: Icon(
                Icons.headset_mic,
                color: AppConfig.papayaOrange,
              ),
              label: 'Pit Wall',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.sports_esports_outlined,
                color: AppConfig.greyText,
              ),
              selectedIcon: Icon(
                Icons.sports_esports,
                color: AppConfig.papayaOrange,
              ),
              label: 'Game',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline, color: AppConfig.greyText),
              selectedIcon: Icon(Icons.person, color: AppConfig.papayaOrange),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
