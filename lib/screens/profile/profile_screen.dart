import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/app_config.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import 'favorite_screen.dart';
import 'feedback_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // [FUNGSI]: Inisialisasi service autentikasi dan image picker kamera / galeri
  final AuthService _authService = AuthService();
  final ImagePicker _picker = ImagePicker();

  Map<String, String> _user = {};
  bool _isLoading = true;
  Uint8List? _imageBytes;
  bool _isBiometricEnabled = false;

  @override
  void initState() {
    super.initState();
    // [FUNGSI]: Memuat session user, foto profil lokal, dan status autentikasi biometrik
    _loadUserData();
  }

  // [FUNGSI]: Mengambil data akun user, foto Base64 tersimpan di SharedPreferences, dan status biometrik
  Future<void> _loadUserData() async {
    final user = await _authService.getCurrentUser();
    final String userId = user['user_id'] ?? '';

    final prefs = await SharedPreferences.getInstance();

    final savedImageString = prefs.getString('profile_image_base64_$userId');
    Uint8List? decodedImage;
    if (savedImageString != null) {
      decodedImage = base64Decode(savedImageString);
    }

    final bioEnabled = await _authService.isBiometricEnabled();

    if (!mounted) return;
    setState(() {
      _user = user;
      _imageBytes = decodedImage;
      _isBiometricEnabled = bioEnabled;
      _isLoading = false;
    });
  }

  // [FUNGSI]: Mengambil gambar dari galeri/kamera, kompresi, dan simpan sebagai string Base64 di SharedPreferences
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 50, // <-- Kualitas kompresi foto profil (skala 0 - 100)
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        final String userId = _user['user_id'] ?? '';

        final prefs = await SharedPreferences.getInstance();
        final base64String = base64Encode(bytes);

        await prefs.setString('profile_image_base64_$userId', base64String);

        if (!mounted) return;
        setState(() => _imageBytes = bytes);

        if (mounted) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: const Text('Foto profil berhasil diperbarui!'),
                backgroundColor: AppConfig.success,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                margin: const EdgeInsets.all(16),
              ),
            );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text('Gagal mengambil foto: $e'),
              backgroundColor: AppConfig.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              margin: const EdgeInsets.all(16),
            ),
          );
      }
    }
  }

  // [UI]: BottomSheet modal pemilihan sumber gambar foto profil (Galeri atau Kamera)
  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppConfig.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Ganti Foto Profil',
              style: TextStyle(
                color: AppConfig.blackText,
                fontSize: 18,
                fontWeight: AppConfig.weightBold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppConfig.papayaOrange),
              title: const Text('Pilih dari Galeri', style: TextStyle(color: AppConfig.blackText)),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppConfig.papayaOrange),
              title: const Text('Ambil dari Kamera', style: TextStyle(color: AppConfig.blackText)),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  // [FUNGSI]: Mengaktifkan atau menonaktifkan fitur autentikasi sidik jari biometrik
  Future<void> _toggleBiometric(bool value) async {
    await _authService.setBiometricEnabled(value);
    setState(() {
      _isBiometricEnabled = value;
    });

    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(value 
                ? 'Login Biometric diaktifkan' 
                : 'Login Biometric dinonaktifkan'),
            backgroundColor: value ? AppConfig.success : AppConfig.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
    }
  }

  // [FUNGSI]: Konfirmasi dialog dan pemrosesan logout session akun user
  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppConfig.pureWhite,
        title: const Text('Logout', style: TextStyle(color: AppConfig.blackText)),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?',
            style: TextStyle(color: AppConfig.greyText)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal', style: TextStyle(color: AppConfig.greyText)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: AppConfig.error)),
          ),
        ],
      ),
    );

    // [FUNGSI]: Reset session user dan navigasi kembali ke login screen
    if (confirm == true) {
      await _authService.logout();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppConfig.papayaOrange));
    }

    final username = _user['username'] ?? 'User';
    final fullName = _user['full_name'] ?? 'Papaya Army';
    final avatarUrl = _user['avatar_url'] ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // [UI]: Card profil dengan avatar lingkaran berbingkai oranye papaya
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppConfig.pureWhite,
              borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Kelengkungan sudut kartu profil
              border: Border.all(color: AppConfig.borderGrey),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // [UI]: Avatar foto profil dengan ikon kamera kecil di sudut bawah
                GestureDetector(
                  onTap: _showImageSourceDialog,
                  child: Stack(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppConfig.papayaOrange, width: 3), // <-- Warna dan ketebalan garis tepi avatar
                        ),
                        child: ClipOval(
                          child: _buildAvatarContent(avatarUrl),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppConfig.papayaOrange,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt, color: Colors.black, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // [UI]: Teks nama lengkap user dengan font hitam tebal
                Text(
                  fullName,
                  style: const TextStyle(
                    color: AppConfig.blackText,
                    fontSize: 20, // <-- Ukuran font nama lengkap pengguna
                    fontWeight: AppConfig.weightBlack,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                // [UI]: Teks username akun diawali tanda @
                Text(
                  '@$username',
                  style: const TextStyle(
                    color: AppConfig.greyText,
                    fontSize: 14,
                    fontWeight: AppConfig.weightSemiBold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // [UI]: Card menu navigasi: Balapan Favorit & Kesan Pesan
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
              border: Border.all(color: AppConfig.borderGrey),
            ),
            child: Material(
              color: AppConfig.pureWhite,
              borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.star_outline,
                    title: 'Balapan Favorit',
                    subtitle: 'Lihat daftar sirkuit favoritmu',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const FavoriteScreen()),
                      );
                    },
                  ),
                  const Divider(height: 1, color: AppConfig.borderGrey),
                  _buildMenuItem(
                    icon: Icons.rate_review_outlined,
                    title: 'Kesan & Pesan',
                    subtitle: 'Tulis kesan & pesan untuk mata kuliah PAM',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const FeedbackScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // [UI]: Toggle switcher untuk mengaktifkan / menonaktifkan Login Biometrik
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
              border: Border.all(color: AppConfig.borderGrey),
            ),
            child: Material(
              color: AppConfig.pureWhite,
              borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                activeThumbColor: AppConfig.papayaOrange, // <-- Warna tombol toggle switch saat aktif
                value: _isBiometricEnabled,
                onChanged: _toggleBiometric,
                title: const Text(
                  'Login Biometric',
                  style: TextStyle(
                    color: AppConfig.blackText,
                    fontWeight: AppConfig.weightBold,
                    fontSize: 14,
                  ),
                ),
                subtitle: const Text(
                  'Pindai sidik jari untuk login cepat',
                  style: TextStyle(color: AppConfig.greyText, fontSize: 12),
                ),
                secondary: const Icon(
                  Icons.fingerprint, 
                  color: AppConfig.papayaOrange,
                  size: 28,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              ),
            ),
          ),

          const SizedBox(height: 32),

          // [UI]: Tombol Logout akun dengan border merah terang
          OutlinedButton.icon(
            onPressed: _handleLogout,
            icon: const Icon(Icons.logout, color: AppConfig.error),
            label: const Text(
              'LOGOUT',
              style: TextStyle(
                color: AppConfig.error,
                fontWeight: AppConfig.weightBold,
                letterSpacing: 1,
              ),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: AppConfig.error, width: 1.5), // <-- Garis tepi merah tombol logout
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // [UI]: Widget penampil foto profil (Base64 memori, URL network, atau ikon fallback)
  Widget _buildAvatarContent(String networkUrl) {
    if (_imageBytes != null) {
      return Image.memory(_imageBytes!, fit: BoxFit.cover);
    }

    if (networkUrl.isNotEmpty) {
      return Image.network(
        networkUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildDefaultAvatar(),
      );
    }

    return _buildDefaultAvatar();
  }

  // [UI]: Avatar default oranye jika user belum mengatur foto profil
  Widget _buildDefaultAvatar() {
    return Container(
      color: AppConfig.lightOrange,
      child: const Icon(
        Icons.person,
        size: 50,
        color: AppConfig.papayaOrange,
      ),
    );
  }

  // [UI]: Template list item menu navigasi profil dengan trailing chevron icon
  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppConfig.papayaOrange), // <-- Warna aksen ikon menu profil
      title: Text(
        title,
        style: const TextStyle(
          color: AppConfig.blackText,
          fontWeight: AppConfig.weightBold,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: AppConfig.greyText,
          fontSize: 12,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppConfig.greyText),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    );
  }
}
