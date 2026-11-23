import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import '../../services/auth_service.dart';
import '../main_navigation.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // [FUNGSI]: Inisialisasi service autentikasi dan controller text input form
  final AuthService _authService = AuthService();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isRegisterMode = false; // <-- Ubah ke true jika ingin default membuka form pendaftaran
  bool _isLoading = false;
  bool _obscurePassword = true;

  bool _isOfflineMode = false; // <-- Ubah ke true jika ingin default mode offline

  // [FUNGSI]: Aturan validasi password (panjang min 8, kombinasi besar-kecil, angka)
  bool get _hasMinLength => _passwordController.text.length >= 8; // <-- Ubah batas minimal karakter password di sini
  bool get _hasUpperAndLower =>
      RegExp(r'[A-Z]').hasMatch(_passwordController.text) &&
      RegExp(r'[a-z]').hasMatch(_passwordController.text);
  bool get _hasNumber => RegExp(r'[0-9]').hasMatch(_passwordController.text);

  bool _hasActiveSession = false;
  bool _isBiometricEnabled = true;
  bool _isSessionOffline = false;
  String _activeUsername = '';
  int _remainingMinutes = 0;

  @override
  void initState() {
    super.initState();
    // [FUNGSI]: Cek ketersediaan session login aktif dan status biometrik saat inisialisasi
    _checkSessionStatus();
    _passwordController.addListener(() {
      if (_isRegisterMode && mounted) {
        setState(() {});
      }
    });
  }

  // [FUNGSI]: Memeriksa validitas session login dan menghitung sisa waktu aktif
  Future<void> _checkSessionStatus() async {
    final valid = await _authService.hasValidSession();
    final bioEnabled = await _authService.isBiometricEnabled();

    if (valid) {
      final user = await _authService.getCurrentUser();
      final minutes = await _authService.getRemainingSessionMinutes();
      if (!mounted) return;
      setState(() {
        _hasActiveSession = true;
        _isBiometricEnabled = bioEnabled;
        _activeUsername = user['username'] ?? '';
        _isSessionOffline = user['is_offline_mode'] == 'true';
        _remainingMinutes = minutes;
        _usernameController.text = _activeUsername;
      });
    } else {
      if (!mounted) return;
      setState(() {
        _hasActiveSession = false;
        _isBiometricEnabled = bioEnabled;
        _activeUsername = '';
        _isSessionOffline = false;
        _remainingMinutes = 0;
      });
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _fullNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // [FUNGSI]: Validasi input form dan submit autentikasi (login/register)
  Future<void> _submitAuth() async {
    final username = _usernameController.text.trim();
    final fullName = _fullNameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty ||
        password.isEmpty ||
        (_isRegisterMode && fullName.isEmpty)) {
      _showMessage('Harap lengkapi semua kolom!', isError: true);
      return;
    }

    if (_isRegisterMode) {
      if (!_hasMinLength) {
        _showMessage('Password minimal harus 8 karakter!', isError: true);
        return;
      }
      if (!_hasUpperAndLower) {
        _showMessage(
          'Password harus mengandung kombinasi huruf besar dan huruf kecil!',
          isError: true,
        );
        return;
      }
      if (!_hasNumber) {
        _showMessage(
          'Password harus mengandung setidaknya 1 angka (0-9)!',
          isError: true,
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    String? errorMessage;
    if (_isRegisterMode) {
      errorMessage = await _authService.registerUser(
        username: username,
        fullName: fullName,
        password: password,
        isOffline: _isOfflineMode,
      );
    } else {
      errorMessage = await _authService.loginUser(
        username: username,
        password: password,
        isOffline: _isOfflineMode,
      );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    // [FUNGSI]: Navigasi ke halaman utama setelah login atau registrasi berhasil
    if (errorMessage == null) {
      final modeText = _isOfflineMode ? 'OFFLINE' : 'ONLINE';
      _showMessage(
        'Login $modeText berhasil! Session aktif selama ${AuthService.sessionTimeout.inMinutes} menit.',
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    } else {
      _showMessage(errorMessage, isError: true);
    }
  }

  // [FUNGSI]: Proses autentikasi menggunakan sensor biometrik (Fingerprint)
  Future<void> _handleBiometricLogin() async {
    setState(() => _isLoading = true);
    final errorMessage = await _authService.loginWithBiometric();
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (errorMessage == null) {
      _showMessage('Login Biometric berhasil!');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    } else {
      _showMessage(errorMessage, isError: true);
      _checkSessionStatus();
    }
  }

  // [UI]: SnackBar feedback melayang dengan background warna status sukses / error
  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppConfig.error : AppConfig.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  // [UI]: Styling input field text (border radius, padding, warna focus border)
  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppConfig.greyText, fontSize: 13),
      prefixIcon: Icon(icon, color: AppConfig.papayaOrange, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppConfig.offWhite,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
        borderSide: const BorderSide(color: AppConfig.borderGrey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
        borderSide:
            const BorderSide(color: AppConfig.papayaOrange, width: 1.5), // <-- Garis tepi oranye saat field fokus
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool canUseBiometric = _hasActiveSession && _isBiometricEnabled;

    // [UI]: Scaffold background putih bersih
    return Scaffold(
      backgroundColor: AppConfig.pureWhite,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // [UI]: Asset logo McLaren dan teks alternatif jika gambar gagal dimuat
                Center(
                  child: Image.asset(
                    'assets/mclaren.png',
                    height: 100,
                    errorBuilder: (_, _, _) => const Text(
                      'McLAREN',
                      style: TextStyle(
                        color: AppConfig.blackText,
                        fontSize: 28,
                        fontWeight: AppConfig.weightBlack,
                        letterSpacing: 3,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // [UI]: Judul header form (Daftar / Login)
                Text(
                  _isRegisterMode ? 'Daftar' : 'Login',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppConfig.blackText,
                    fontSize: 25, // <-- Ukuran font judul formulir
                    fontWeight: AppConfig.weightBold,
                  ),
                ),
                const SizedBox(height: 24),

                // [UI]: Banner informasi session aktif pengguna
                if (!_isRegisterMode && _hasActiveSession)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppConfig.lightOrange,
                      borderRadius:
                          BorderRadius.circular(AppConfig.radiusMedium),
                      border: Border.all(
                        color: AppConfig.papayaOrange.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user,
                            color: AppConfig.papayaOrange, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Session aktif @$_activeUsername (Sisa $_remainingMinutes menit).\nMode: ${_isSessionOffline ? "OFFLINE" : "ONLINE"}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppConfig.blackText,
                              height: 1.4,
                              fontWeight: AppConfig.weightSemiBold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // [UI]: Banner informasi saat tidak ada session aktif
                if (!_isRegisterMode && !_hasActiveSession)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppConfig.offWhite,
                      borderRadius:
                          BorderRadius.circular(AppConfig.radiusMedium),
                      border: Border.all(color: AppConfig.borderGrey),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: AppConfig.greyText, size: 22),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tidak ada session aktif, silakan login terlebih dahulu.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppConfig.greyText,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (!_isRegisterMode) const SizedBox(height: 16),

                // [UI]: Card container putih untuk form input autentikasi
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppConfig.pureWhite,
                    borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Radius sudut lengkungan kartu formulir
                    border: Border.all(color: AppConfig.borderGrey),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // [UI]: Toggle switcher pemilih mode ONLINE / OFFLINE
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppConfig.offWhite,
                          borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
                          border: Border.all(color: AppConfig.borderGrey),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _isOfflineMode = false),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: !_isOfflineMode 
                                        ? AppConfig.papayaOrange // <-- Warna tab aktif mode Online
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                                  ),
                                  child: Text(
                                    'ONLINE',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: AppConfig.weightBold,
                                      color: !_isOfflineMode 
                                          ? AppConfig.pureWhite 
                                          : AppConfig.greyText,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _isOfflineMode = true),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _isOfflineMode 
                                        ? AppConfig.anthraciteDark // <-- Warna tab aktif mode Offline
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                                  ),
                                  child: Text(
                                    'OFFLINE',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: AppConfig.weightBold,
                                      color: _isOfflineMode 
                                          ? AppConfig.pureWhite 
                                          : AppConfig.greyText,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // [UI]: Input field nama lengkap (khusus mode registrasi)
                      if (_isRegisterMode) ...[
                        TextField(
                          controller: _fullNameController,
                          style: const TextStyle(color: AppConfig.blackText),
                          decoration: _inputDecoration(
                            label: 'Nama Lengkap',
                            icon: Icons.badge_outlined,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      // [UI]: Input field username
                      TextField(
                        controller: _usernameController,
                        style: const TextStyle(color: AppConfig.blackText),
                        decoration: _inputDecoration(
                          label: 'Username',
                          icon: Icons.person_outline,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // [UI]: Input field password dengan tombol toggle visibilitas
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style: const TextStyle(color: AppConfig.blackText),
                        decoration: _inputDecoration(
                          label: 'Password',
                          icon: Icons.lock_outline,
                          suffix: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: AppConfig.greyText,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),
                      // [UI]: Indikator pemenuhan aturan kombinasi password
                      if (_isRegisterMode) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppConfig.offWhite,
                            borderRadius: BorderRadius.circular(
                              AppConfig.radiusSmall,
                            ),
                            border: Border.all(color: AppConfig.borderGrey),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Aturan Password:',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: AppConfig.weightBold,
                                  color: AppConfig.greyText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _buildRuleItem(
                                'Minimal 8 karakter',
                                _hasMinLength,
                              ),
                              const SizedBox(height: 4),
                              _buildRuleItem(
                                'Kombinasi huruf besar & kecil (A-z)',
                                _hasUpperAndLower,
                              ),
                              const SizedBox(height: 4),
                              _buildRuleItem(
                                'Mengandung setidaknya 1 angka (0-9)',
                                _hasNumber,
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      // [UI]: Tombol submit utama (DAFTAR AKUN / LOGIN)
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isOfflineMode 
                                ? AppConfig.anthraciteDark 
                                : AppConfig.papayaOrange, // <-- Warna tombol utama (Oranye: Online, Gelap: Offline)
                            foregroundColor: _isOfflineMode 
                                ? AppConfig.pureWhite 
                                : Colors.black,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  AppConfig.radiusMedium),
                            ),
                          ),
                          onPressed: _isLoading ? null : _submitAuth,
                          child: _isLoading
                              ? SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: _isOfflineMode 
                                        ? AppConfig.pureWhite 
                                        : Colors.black,
                                  ),
                                )
                              : Text(
                                  _isRegisterMode
                                      ? 'DAFTAR AKUN'
                                      : 'LOGIN',
                                  style: const TextStyle(
                                    fontWeight: AppConfig.weightBlack,
                                    fontSize: 14,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // [UI]: Tombol Login Biometrik dengan border oranye saat aktif
                if (!_isRegisterMode)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(
                        color: canUseBiometric
                            ? AppConfig.papayaOrange // <-- Warna garis border tombol biometric saat aktif
                            : AppConfig.borderGrey,
                        width: canUseBiometric ? 1.5 : 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppConfig.radiusMedium),
                      ),
                    ),
                    onPressed: _isLoading ? null : _handleBiometricLogin,
                    icon: Icon(
                      canUseBiometric ? Icons.fingerprint : Icons.lock,
                      size: 26,
                      color: canUseBiometric
                          ? AppConfig.papayaOrange
                          : AppConfig.greyText,
                    ),
                    label: Text(
                      'LOGIN BIOMETRIC',
                      style: TextStyle(
                        color: canUseBiometric
                            ? AppConfig.papayaOrange
                            : AppConfig.greyText,
                        fontWeight: AppConfig.weightSemiBold,
                        fontSize: 13,
                      ),
                    ),
                  ),

                const SizedBox(height: 12),

                // [UI]: Tombol beralih mode form (Sudah punya akun / Belum punya akun)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isRegisterMode = !_isRegisterMode;
                    });
                  },
                  child: Text(
                    _isRegisterMode
                        ? 'Sudah punya akun? Login di sini'
                        : 'Belum punya akun? Daftar sekarang',
                    style: const TextStyle(
                      color: AppConfig.papayaOrange, // <-- Warna teks navigasi alih formulir
                      fontWeight: AppConfig.weightSemiBold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // [UI]: Item status checklist aturan password
  Widget _buildRuleItem(String text, bool isMet) {
    return Row(
      children: [
        Icon(
          isMet ? Icons.check_circle : Icons.circle_outlined,
          size: 13,
          color: isMet ? AppConfig.success : AppConfig.greyText, // <-- Indikator warna aturan terpenuhi
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 11,
            color: isMet ? AppConfig.success : AppConfig.greyText,
            fontWeight: isMet ? AppConfig.weightSemiBold : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
