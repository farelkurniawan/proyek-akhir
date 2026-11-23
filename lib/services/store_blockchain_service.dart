import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';

// [FUNGSI]: Service manajemen transaksi toko, kurs mata uang, dan verifikasi sertifikat Blockchain
class StoreBlockchainService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // [FUNGSI]: Mengambil katalog data merchandise resmi dari database Supabase
  Future<List<Map<String, dynamic>>> fetchMerchandise() async {
    final response = await _supabase
        .from('merchandise')
        .select()
        .order('id', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  // [FUNGSI]: Akses box Hive untuk menyimpan data keranjang belanja sementara
  Box get _localBox => Hive.box(AppConfig.localDataBox);

  // [FUNGSI]: Membaca daftar item keranjang belanja user dari Hive
  List<Map<String, dynamic>> getCartItems(String userId) {
    if (userId.isEmpty) return [];
    final rawList = _localBox.get('shopping_cart_$userId', defaultValue: []);
    if (rawList is List) {
      return rawList
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    }
    return [];
  }

  // [FUNGSI]: Menyimpan status terkini isi keranjang belanja user ke Hive
  Future<void> saveCartItems(String userId, List<Map<String, dynamic>> items) async {
    if (userId.isEmpty) return;
    await _localBox.put('shopping_cart_$userId', items);
  }

  // [FUNGSI]: Mengosongkan keranjang belanja user di Hive box
  Future<void> clearCart(String userId) async {
    if (userId.isEmpty) return;
    await _localBox.delete('shopping_cart_$userId');
  }

  // [FUNGSI]: Mengambil kurs konversi nilai tukar mata uang asing secara real-time via Currency API
  Future<Map<String, double>> fetchExchangeRates() async {
    final Map<String, double> fallbackRates = {
      'GBP': 1.0,
      'IDR': 20500.0,
      'USD': 1.30,
      'EUR': 1.18,
    };

    try {
      final response = await http
          .get(Uri.parse(AppConfig.currencyApiUrl))
          .timeout(const Duration(seconds: 8)); // <-- Batas waktu request API kurs mata uang (8 detik)

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final rates = data['rates'] as Map<String, dynamic>;
        return {
          'GBP': 1.0,
          'IDR': (rates['IDR'] as num).toDouble(),
          'USD': (rates['USD'] as num).toDouble(),
          'EUR': (rates['EUR'] as num).toDouble(),
        };
      }
      return fallbackRates;
    } catch (_) {
      return fallbackRates;
    }
  }

  // [FUNGSI]: Format nilai harga produk ke format mata uang terpilih (IDR, USD, EUR, GBP)
  String formatCurrency(
    double priceInGbp,
    String currencyCode,
    Map<String, double> rates,
  ) {
    final rate = rates[currencyCode] ?? 1.0;
    final converted = priceInGbp * rate;

    switch (currencyCode) {
      case 'IDR':
        final formatter = NumberFormat.currency(
          locale: 'id_ID',
          symbol: 'Rp ',
          decimalDigits: 0,
        );
        return formatter.format(converted);
      case 'USD':
        return '\$${converted.toStringAsFixed(2)}';
      case 'EUR':
        return '€${converted.toStringAsFixed(2)}';
      case 'GBP':
      default:
        return '£${converted.toStringAsFixed(2)}';
    }
  }

  // [FUNGSI]: Menghitung kode hash kriptografi SHA-256 dari data blok dan hash blok sebelumnya
  String calculateBlockHash({
    required int blockIndex,
    required String username,
    required String itemName,
    required String timestamp,
    required String previousHash,
  }) {
    final rawData = '$blockIndex|$username|$itemName|$timestamp|$previousHash';
    final bytes = utf8.encode(rawData);
    return sha256.convert(bytes).toString();
  }

  // [FUNGSI]: Checkout transaksi belanja dan mencetak sertifikat blok baru ke blockchain ledger di Supabase
  Future<String?> processCheckoutToBlockchain({
    required String userId,
    required String username,
    required List<Map<String, dynamic>> cartItems,
    required String paymentMethod,
  }) async {
    try {
      // [FUNGSI]: Mengambil blok terakhir user dari database untuk menyambung rantai hash
      final lastBlocks = await _supabase
          .from('blockchain_ledger')
          .select()
          .eq('user_id', userId)
          .order('block_index', ascending: false)
          .limit(1);

      int nextIndex = 1; // <-- Nomor urut awal indeks blok
      String previousHash = '00000000000000000000000000000000'; // <-- Nilai hash awal blok pertama (Genesis Block)

      if (lastBlocks.isNotEmpty) {
        final lastBlock = lastBlocks.first;
        nextIndex = (lastBlock['block_index'] as int) + 1;
        previousHash = lastBlock['current_hash'].toString();
      }

      // [FUNGSI]: Iterasi setiap produk untuk dicetak satu per satu menjadi sertifikat blok blockchain
      for (final cartItem in cartItems) {
        final String name = cartItem['name'].toString();
        final int qty = cartItem['qty'] as int;

        for (int unit = 1; unit <= qty; unit++) {
          final String unitLabel = qty > 1 ? ' (Unit $unit/$qty)' : '';
          final String formattedItemRecord = '$name$unitLabel - $paymentMethod';

          final String safeItemName = formattedItemRecord.length > 145 // <-- Batas panjang karakter nama produk di blok (145 karakter)
              ? formattedItemRecord.substring(0, 145)
              : formattedItemRecord;

          final String timestamp =
              DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());

          final String currentHash = calculateBlockHash(
            blockIndex: nextIndex,
            username: username,
            itemName: safeItemName,
            timestamp: timestamp,
            previousHash: previousHash,
          );

          // [FUNGSI]: Menyimpan blok baru ke tabel blockchain_ledger di Supabase
          await _supabase.from('blockchain_ledger').insert({
            'block_index': nextIndex,
            'user_id': userId,
            'username': username,
            'item_name': safeItemName,
            'timestamp': timestamp,
            'previous_hash': previousHash,
            'current_hash': currentHash,
          });

          previousHash = currentHash;
          nextIndex++;
        }
      }

      await clearCart(userId);
      return null;
    } catch (e) {
      return 'Gagal memproses transaksi checkout: $e';
    }
  }

  // [FUNGSI]: Query mengambil seluruh daftar blok blockchain user dari tabel Supabase
  Future<List<Map<String, dynamic>>> fetchUserBlockchainLedger(
    String userId,
  ) async {
    if (userId.isEmpty) return [];
    final response = await _supabase
        .from('blockchain_ledger')
        .select()
        .eq('user_id', userId)
        .order('block_index', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  // [FUNGSI]: Algoritma verifikasi keutuhan rantai: mencocokkan hash live vs hash asal dan memeriksa keterhubungan rantai
  List<Map<String, dynamic>> verifyBlockchain(
    List<Map<String, dynamic>> blocks,
  ) {
    final List<Map<String, dynamic>> verifiedList = [];
    bool chainBrokenSoFar = false;

    for (int i = 0; i < blocks.length; i++) {
      final block = Map<String, dynamic>.from(blocks[i]);
      final int index = block['block_index'] as int;
      final String username = block['username'].toString();
      final String itemName = block['item_name'].toString();
      final String timestamp = block['timestamp'].toString();
      final String storedPrevHash = block['previous_hash'].toString();
      final String originalMintHash = block['current_hash'].toString();

      final String liveCalculatedHash = calculateBlockHash(
        blockIndex: index,
        username: username,
        itemName: itemName,
        timestamp: timestamp,
        previousHash: storedPrevHash,
      );

      final bool isDataTampered = liveCalculatedHash != originalMintHash;
      bool isPrevLinkMismatch = false;
      String errorReason = '';
      bool isBlockValid = true;

      // [FUNGSI]: Deteksi manipulasi data jika hash live berbeda dengan hash segel awal
      if (isDataTampered) {
        isBlockValid = false;
        chainBrokenSoFar = true;
        errorReason =
            'DATA BLOK #$index DIMANIPULASI! Kode CURR HASH berubah secara real-time dan tidak lagi sesuai dengan segel asli.';
      }

      // [FUNGSI]: Validasi Genesis Block dan keterhubungan rantai dengan blok sebelumnya
      if (i == 0) {
        if (storedPrevHash != '00000000000000000000000000000000') {
          isBlockValid = false;
          chainBrokenSoFar = true;
          errorReason = 'Blok #1 (Genesis Block) tidak valid!';
        }
      } else {
        final prevBlock = verifiedList[i - 1];
        final String prevBlockLiveHash =
            prevBlock['live_current_hash'].toString();

        if (storedPrevHash != prevBlockLiveHash) {
          isPrevLinkMismatch = true;
          isBlockValid = false;
          chainBrokenSoFar = true;
          if (errorReason.isEmpty) {
            errorReason =
                'RANTAI PUTUS! PREV HASH pada Blok #$index tidak cocok dengan CURR HASH Blok #${index - 1} yang telah berubah!';
          }
        } else if (chainBrokenSoFar) {
          isBlockValid = false;
          if (errorReason.isEmpty) {
            errorReason =
                'RANTAI TIDAK VALID karena blok sebelumnya telah rusak.';
          }
        }
      }

      block['original_mint_hash'] = originalMintHash;
      block['live_current_hash'] = liveCalculatedHash;
      block['is_data_tampered'] = isDataTampered;
      block['is_prev_link_mismatch'] = isPrevLinkMismatch;
      block['is_valid'] = isBlockValid;
      block['error_reason'] = errorReason;

      verifiedList.add(block);
    }

    return verifiedList;
  }

  // [FUNGSI]: Simulasi modifikasi nama produk di Supabase untuk menguji pembuktian sistem proteksi blockchain
  Future<void> tamperBlockItemName({
    required String userId,
    required int blockIndex,
    required String newItemName,
  }) async {
    await _supabase
        .from('blockchain_ledger')
        .update({'item_name': newItemName.trim()})
        .eq('user_id', userId)
        .eq('block_index', blockIndex);
  }
}
