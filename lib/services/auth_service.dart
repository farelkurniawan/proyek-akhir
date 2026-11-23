import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// [FUNGSI]: Service autentikasi pengguna (online Supabase, offline Hive, dan Biometrik)
class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final LocalAuthentication _localAuth = LocalAuthentication();

  // [FUNGSI]: Batas durasi timeout session aktif pengguna (60 menit)
  static const Duration sessionTimeout = Duration(minutes: 60); // <-- Batas durasi kedaluwarsa sesi login (60 menit)

  static const String _offlineUsersBox = 'pam_offline_users';

  // [FUNGSI]: Membuka box Hive lokal untuk penyimpanan kredensial akun offline
  Future<Box> _getOfflineBox() async {
    if (!Hive.isBoxOpen(_offlineUsersBox)) {
      return await Hive.openBox(_offlineUsersBox);
    }
    return Hive.box(_offlineUsersBox);
  }

  // [FUNGSI]: Enkripsi keamanan password pengguna menggunakan hashing SHA-256
  String hashPassword(String plainPassword) {
    final bytes = utf8.encode(plainPassword.trim());
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // [FUNGSI]: Logika validasi kekuatan password (min 8 karakter, kombinasi besar-kecil, angka)
  static String? validatePassword(String password) {
    if (password.length < 8) { // <-- Ubah batas minimal karakter password di sini
      return 'Password minimal harus 8 karakter!';
    }
    if (!RegExp(r'[A-Z]').hasMatch(password) || !RegExp(r'[a-z]').hasMatch(password)) {
      return 'Password harus mengandung kombinasi huruf besar dan huruf kecil!';
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return 'Password harus mengandung setidaknya 1 angka!';
    }
    return null;
  }

  // [FUNGSI]: Registrasi akun baru ke database Supabase (online) atau Hive box (offline)
  Future<String?> registerUser({
    required String username,
    required String fullName,
    required String password,
    bool isOffline = false,
  }) async {
    try {
      final passError = validatePassword(password);
      if (passError != null) {
        return passError;
      }
      final cleanUsername = username.trim().toLowerCase();
      final encryptedPassword = hashPassword(password);

      // [FUNGSI]: Alur pendaftaran akun offline ke local storage Hive
      if (isOffline) {
        final box = await _getOfflineBox();
        if (box.containsKey(cleanUsername)) {
          return 'Username "$cleanUsername" sudah terdaftar secara offline!';
        }

        final avatarUrl =
            'https://ui-avatars.com/api/?name=${Uri.encodeComponent(fullName.trim())}&background=FF8000&color=fff';
        final localId = 'offline_${DateTime.now().millisecondsSinceEpoch}';

        final newUser = {
          'id': localId,
          'username': cleanUsername,
          'full_name': fullName.trim(),
          'password_hash': encryptedPassword,
          'avatar_url': avatarUrl,
        };

        await box.put(cleanUsername, newUser);
        await _createSession(newUser, isOffline: true);
        await _syncDataFromCloudToLocal(localId);
        return null;
      }

      // [FUNGSI]: Alur pendaftaran akun online ke tabel users di Supabase
      final existingUser = await _supabase
          .from('users')
          .select()
          .eq('username', cleanUsername)
          .maybeSingle();

      if (existingUser != null) {
        return 'Username "$cleanUsername" sudah terdaftar!';
      }

      final avatarUrl =
          'https://ui-avatars.com/api/?name=${Uri.encodeComponent(fullName.trim())}&background=FF8000&color=fff';

      final newUser = await _supabase
          .from('users')
          .insert({
            'username': cleanUsername,
            'full_name': fullName.trim(),
            'password_hash': encryptedPassword,
            'avatar_url': avatarUrl,
          })
          .select()
          .single();

      await _createSession(newUser, isOffline: false);
      await _syncDataFromCloudToLocal(newUser['id'].toString());

      return null;
    } catch (e) {
      return 'Gagal mendaftar: $e';
    }
  }

  // [FUNGSI]: Verifikasi kredensial login pengguna secara online (Supabase) atau offline (Hive)
  Future<String?> loginUser({
    required String username,
    required String password,
    bool isOffline = false,
  }) async {
    try {
      final cleanUsername = username.trim().toLowerCase();
      final encryptedPassword = hashPassword(password);

      // [FUNGSI]: Verifikasi login mode offline dari Hive box
      if (isOffline) {
        final box = await _getOfflineBox();
        final rawUser = box.get(cleanUsername);

        if (rawUser == null) {
          return 'Username atau password salah (Offline)!';
        }

        final user = Map<String, dynamic>.from(rawUser as Map);
        if (user['password_hash'] != encryptedPassword) {
          return 'Username atau password salah (Offline)!';
        }

        await _createSession(user, isOffline: true);
        await _syncDataFromCloudToLocal(user['id'].toString());
        return null;
      }

      // [FUNGSI]: Verifikasi login mode online query ke database Supabase
      final user = await _supabase
          .from('users')
          .select()
          .eq('username', cleanUsername)
          .eq('password_hash', encryptedPassword)
          .maybeSingle();

      if (user == null) {
        return 'Username atau password salah!';
      }

      await _createSession(user, isOffline: false);
      await _syncDataFromCloudToLocal(user['id'].toString());

      return null;
    } catch (e) {
      return 'Gagal login: $e';
    }
  }

  Future<void> _syncDataFromCloudToLocal(String userId) async {
  }

  // [FUNGSI]: Menyimpan informasi session user aktif ke SharedPreferences
  Future<void> _createSession(Map<String, dynamic> user, {bool isOffline = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final expiryTime = DateTime.now().add(sessionTimeout).millisecondsSinceEpoch;

    await prefs.setBool('has_active_session', true); // <-- Menandai status sesi login aktif
    await prefs.setBool('is_offline_mode', isOffline);
    await prefs.setInt('session_expiry', expiryTime);
    await prefs.setString('user_id', user['id'].toString());
    await prefs.setString('username', user['username'].toString());
    await prefs.setString('full_name', user['full_name'].toString());
    await prefs.setString('avatar_url', user['avatar_url'].toString());

    if (!prefs.containsKey('biometric_enabled')) {
      await prefs.setBool('biometric_enabled', true); // <-- Default status aktif autentikasi biometrik
    }
  }

  // [FUNGSI]: Mengecek apakah session yang aktif saat ini merupakan mode offline
  Future<bool> isOfflineMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_offline_mode') ?? false;
  }

  // [FUNGSI]: Memeriksa validitas masa aktif session login pengguna
  Future<bool> hasValidSession() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSession = prefs.getBool('has_active_session') ?? false;
    final userId = prefs.getString('user_id') ?? '';
    final expiryMillis = prefs.getInt('session_expiry') ?? 0;
    final isOffline = prefs.getBool('is_offline_mode') ?? false;

    if (!hasSession || userId.isEmpty || expiryMillis == 0) return false;

    final nowMillis = DateTime.now().millisecondsSinceEpoch;
    if (nowMillis > expiryMillis) {
      await logout();
      return false;
    }

    if (isOffline) {
      return true;
    }

    try {
      final userInDb = await _supabase.from('users').select('id').eq('id', userId).maybeSingle();
      if (userInDb == null) {
        await logout();
        return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  // [FUNGSI]: Menghitung sisa durasi waktu session aktif dalam satuan menit
  Future<int> getRemainingSessionMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    final expiryMillis = prefs.getInt('session_expiry') ?? 0;
    final diff = expiryMillis - DateTime.now().millisecondsSinceEpoch;
    if (diff <= 0) return 0; // <-- Kembalikan 0 menit jika sesi telah kedaluwarsa
    return Duration(milliseconds: diff).inMinutes + 1; // <-- Pembulatan sisa durasi menit sesi
  }

  // [FUNGSI]: Mengambil profil lengkap user yang sedang aktif dari SharedPreferences
  Future<Map<String, String>> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'user_id': prefs.getString('user_id') ?? '',
      'username': prefs.getString('username') ?? '',
      'full_name': prefs.getString('full_name') ?? '',
      'avatar_url': prefs.getString('avatar_url') ?? '',
      'is_offline_mode': (prefs.getBool('is_offline_mode') ?? false).toString(),
    };
  }

  // [FUNGSI]: Menghapus session aktif pengguna dari SharedPreferences saat logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('has_active_session');
    await prefs.remove('is_offline_mode');
    await prefs.remove('session_expiry');
    await prefs.remove('user_id');
    await prefs.remove('username');
    await prefs.remove('full_name');
    await prefs.remove('avatar_url');
  }

  // [FUNGSI]: Mengecek pengaturan apakah fitur biometrik diaktifkan oleh pengguna
  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('biometric_enabled') ?? true; // <-- Default bernilai true untuk biometrik
  }

  // [FUNGSI]: Menyimpan status pengaktifan login biometrik ke SharedPreferences
  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_enabled', enabled);
  }

  // [FUNGSI]: Otentikasi login cepat menggunakan pemindaian sidik jari perangkat (Fingerprint)
  Future<String?> loginWithBiometric() async {
    try {
      final sessionValid = await hasValidSession();
      if (!sessionValid) return 'Session berakhir. Silakan login manual!';

      final bioEnabled = await isBiometricEnabled();
      if (!bioEnabled) return 'Login Biometric dinonaktifkan.';

      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      if (!canCheck || !isSupported) return 'Perangkat tidak mendukung Biometric.';

      // [FUNGSI]: Menampilkan dialog pemindaian biometrik bawaan sistem operasi
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Pindai sidik jari untuk melanjutkan session', // <-- Pesan prompt otentikasi biometrik
      );

      if (authenticated) {
        final prefs = await SharedPreferences.getInstance();
        final newExpiry = DateTime.now().add(sessionTimeout).millisecondsSinceEpoch;
        await prefs.setInt('session_expiry', newExpiry);

        final userId = prefs.getString('user_id') ?? '';
        await _syncDataFromCloudToLocal(userId);

        return null;
      } else {
        return 'Autentikasi sidik jari dibatalkan.';
      }
    } catch (e) {
      return 'Gagal memverifikasi Biometric.';
    }
  }
}
