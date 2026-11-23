import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import '../../services/auth_service.dart';
import '../../services/store_blockchain_service.dart';

class StoreVaultScreen extends StatefulWidget {
  const StoreVaultScreen({super.key});

  @override
  State<StoreVaultScreen> createState() => _StoreVaultScreenState();
}

class _StoreVaultScreenState extends State<StoreVaultScreen>
    with SingleTickerProviderStateMixin {
  // [FUNGSI]: Tab controller navigasi dua layar (Store & Blockchain Vault)
  late TabController _tabController;
  final StoreBlockchainService _service = StoreBlockchainService();
  final AuthService _authService = AuthService();

  List<Map<String, dynamic>> _allMerchandise = [];
  List<Map<String, dynamic>> _cartItems = [];
  Map<String, double> _exchangeRates = {
    'GBP': 1.0, // <-- Nilai basis kurs mata uang Poundsterling
    'IDR': 20500.0, // <-- Nilai kurs Rupiah per 1 GBP
    'USD': 1.30, // <-- Nilai kurs Dolar Amerika per 1 GBP
    'EUR': 1.18, // <-- Nilai kurs Euro per 1 GBP
  };
  String _selectedCurrency = 'GBP'; // <-- Mata uang default tampilan toko
  String _selectedCategory = 'Semua'; // <-- Filter kategori default produk
  String _searchQuery = '';
  bool _isLoadingStore = true;

  List<Map<String, dynamic>> _verifiedBlocks = [];
  bool _isLoadingLedger = true;
  Map<String, String> _currentUser = {};

  final List<String> _categories = [
    'Semua',
    'Apparel',
    'Helmet',
    'Diecast',
    'Accessories',
    'Collectibles',
    'VIP Ticket',
  ];

  final List<String> _currencies = ['GBP', 'IDR', 'USD', 'EUR'];
  final List<String> _paymentMethods = [
    'QRIS',
    'E-Wallet',
    'Virtual Account',
    'Kartu Debit/Kredit Visa',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this); // <-- Jumlah tab navigasi (Store dan Vault)
    // [FUNGSI]: Mengambil data session user, keranjang belanja lokal, katalog merch, dan ledger blockchain
    _loadInitialData();
  }

  // [FUNGSI]: Memuat data awal user, keranjang lokal, katalog merchandise, dan buku besar blockchain
  Future<void> _loadInitialData() async {
    final user = await _authService.getCurrentUser();
    final savedCart = _service.getCartItems(user['user_id'] ?? '');

    if (mounted) {
      setState(() {
        _currentUser = user;
        _cartItems = savedCart;
      });
    }
    await Future.wait([
      _loadStoreData(),
      _loadBlockchainLedger(),
    ]);
  }

  // [FUNGSI]: Memuat katalog merchandise dan kurs konversi mata uang (GBP, IDR, USD, EUR)
  Future<void> _loadStoreData() async {
    setState(() => _isLoadingStore = true);
    try {
      final merch = await _service.fetchMerchandise();
      final rates = await _service.fetchExchangeRates();
      if (!mounted) return;
      setState(() {
        _allMerchandise = merch;
        _exchangeRates = rates;
        _isLoadingStore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingStore = false);
      _showSnackBar('Gagal memuat katalog', isError: true);
    }
  }

  // [FUNGSI]: Mengambil blok sertifikat kepemilikan user dari Supabase/Hive dan memverifikasi keutuhan rantai hash SHA-256
  Future<void> _loadBlockchainLedger() async {
    setState(() => _isLoadingLedger = true);
    try {
      final userId = _currentUser['user_id'] ?? '';
      final rawBlocks = await _service.fetchUserBlockchainLedger(userId);
      final verified = _service.verifyBlockchain(rawBlocks);
      if (!mounted) return;
      setState(() {
        _verifiedBlocks = verified;
        _isLoadingLedger = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingLedger = false);
      _showSnackBar('Gagal memuat vault', isError: true);
    }
  }

  int get _totalCartQty {
    return _cartItems.fold(0, (sum, item) => sum + (item['qty'] as int));
  }

  double get _totalCartPriceGbp {
    return _cartItems.fold(0.0, (sum, item) {
      final price = (item['price_gbp'] as num).toDouble();
      final qty = item['qty'] as int;
      return sum + (price * qty);
    });
  }

  // [FUNGSI]: Menambahkan produk ke keranjang belanja lokal user (Hive)
  Future<void> _addToCart(
    Map<String, dynamic> product, {
    int qtyToAdd = 1,
  }) async {
    final int productId = product['id'] as int;
    final int existingIndex =
        _cartItems.indexWhere((item) => item['id'] == productId);

    setState(() {
      if (existingIndex >= 0) {
        _cartItems[existingIndex]['qty'] =
            (_cartItems[existingIndex]['qty'] as int) + qtyToAdd;
      } else {
        _cartItems.add({
          'id': productId,
          'name': product['name'].toString(),
          'category': product['category'].toString(),
          'price_gbp': (product['price_gbp'] as num).toDouble(),
          'image_url': product['image_url'].toString(),
          'qty': qtyToAdd,
        });
      }
    });

    await _service.saveCartItems(_currentUser['user_id'] ?? '', _cartItems);

    if (!mounted) return;
    _showSnackBar('${product['name']} (x$qtyToAdd) masuk keranjang');
  }

  // [FUNGSI]: Memperbarui kuantitas produk dalam keranjang belanja atau menghapusnya jika 0
  Future<void> _updateCartItemQty(int index, int delta) async {
    setState(() {
      final newQty = (_cartItems[index]['qty'] as int) + delta;
      if (newQty <= 0) {
        _cartItems.removeAt(index);
      } else {
        _cartItems[index]['qty'] = newQty;
      }
    });
    await _service.saveCartItems(_currentUser['user_id'] ?? '', _cartItems);
  }

  // [FUNGSI]: Mengosongkan seluruh isi keranjang belanja lokal di Hive
  Future<void> _clearAllCart() async {
    setState(() => _cartItems.clear());
    await _service.clearCart(_currentUser['user_id'] ?? '');
  }

  // [FUNGSI]: Filter merchandise berdasarkan kata kunci pencarian dan kategori terpilih
  List<Map<String, dynamic>> get _filteredMerchandise {
    return _allMerchandise.where((item) {
      final name = item['name'].toString().toLowerCase();
      final category = item['category'].toString();
      final matchesSearch = name.contains(_searchQuery.toLowerCase());
      final matchesCategory =
          _selectedCategory == 'Semua' || category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  // [UI]: Modal dialog detail merchandise lengkap dengan selector jumlah dan kalkulasi subtotal harga
  void _showProductDetailDialog(Map<String, dynamic> item) {
    int selectedQty = 1;
    final double priceGbp = (item['price_gbp'] as num).toDouble();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final formattedUnitPrice = _service.formatCurrency(
            priceGbp,
            _selectedCurrency,
            _exchangeRates,
          );
          final formattedTotal = _service.formatCurrency(
            priceGbp * selectedQty,
            _selectedCurrency,
            _exchangeRates,
          );

          return AlertDialog(
            backgroundColor: AppConfig.pureWhite,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Radius sudut dialog produk
            ),
            contentPadding: EdgeInsets.zero,
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppConfig.radiusLarge),
                    ),
                    child: Image.network(
                      item['image_url'].toString(),
                      height: 180,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 150,
                        color: AppConfig.offWhite,
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          size: 48,
                          color: AppConfig.papayaOrange,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppConfig.lightOrange,
                            borderRadius:
                                BorderRadius.circular(AppConfig.radiusSmall),
                          ),
                          child: Text(
                            item['category'].toString(),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppConfig.papayaOrange,
                              fontWeight: AppConfig.weightBold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item['name'].toString(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: AppConfig.weightBold,
                            color: AppConfig.blackText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formattedUnitPrice,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: AppConfig.weightBlack,
                            color: AppConfig.papayaOrange, // <-- Warna teks harga merchandise
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item['description']?.toString() ??
                              'Merchandise resmi McLaren F1.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppConfig.greyText,
                            height: 1.4,
                          ),
                        ),
                        const Divider(height: 24, color: AppConfig.borderGrey),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Jumlah',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: AppConfig.weightSemiBold,
                                color: AppConfig.blackText,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  color: AppConfig.greyText,
                                  disabledColor: AppConfig.borderGrey,
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    size: 22,
                                  ),
                                  onPressed: selectedQty > 1 // <-- Batas kuantitas minimal pembelian
                                      ? () =>
                                          setDialogState(() => selectedQty--)
                                      : null,
                                ),
                                Text(
                                  '$selectedQty',
                                  style: const TextStyle(
                                    fontWeight: AppConfig.weightBold,
                                    fontSize: 16,
                                    color: AppConfig.blackText,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    size: 22,
                                    color: AppConfig.papayaOrange,
                                  ),
                                  onPressed: () =>
                                      setDialogState(() => selectedQty++),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Subtotal',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppConfig.greyText,
                              ),
                            ),
                            Text(
                              formattedTotal,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: AppConfig.weightBlack,
                                color: AppConfig.blackText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'Batal',
                  style: TextStyle(color: AppConfig.greyText),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConfig.papayaOrange, // <-- Warna tombol aksi tambah keranjang
                  foregroundColor: AppConfig.pureWhite,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _addToCart(item, qtyToAdd: selectedQty);
                },
                child: const Text(
                  '+ Keranjang',
                  style: TextStyle(fontWeight: AppConfig.weightBold),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // [UI]: BottomSheet keranjang belanja yang menampilkan daftar produk, jumlah, dan tombol Checkout
  void _showCartBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppConfig.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConfig.radiusLarge), // <-- Kelengkungan sudut atas modal keranjang
        ),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final totalFormatted = _service.formatCurrency(
            _totalCartPriceGbp,
            _selectedCurrency,
            _exchangeRates,
          );

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.shopping_cart_outlined,
                          color: AppConfig.papayaOrange,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Keranjang Belanja ($_totalCartQty)',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: AppConfig.weightBold,
                            color: AppConfig.blackText,
                          ),
                        ),
                      ],
                    ),
                    if (_cartItems.isNotEmpty)
                      TextButton(
                        onPressed: () async {
                          await _clearAllCart();
                          setModalState(() {});
                        },
                        child: const Text(
                          'Kosongkan',
                          style: TextStyle(
                            color: AppConfig.error,
                            fontSize: 12,
                            fontWeight: AppConfig.weightSemiBold,
                          ),
                        ),
                      ),
                  ],
                ),
                const Divider(color: AppConfig.borderGrey),
                if (_cartItems.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.shopping_cart_outlined,
                          size: 42,
                          color: AppConfig.borderGrey,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Keranjang belanja masih kosong',
                          style: TextStyle(
                            color: AppConfig.greyText,
                            fontSize: 13,
                            fontWeight: AppConfig.weightSemiBold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppConfig.papayaOrange,
                            side: const BorderSide(
                              color: AppConfig.papayaOrange,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppConfig.radiusSmall,
                              ),
                            ),
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text(
                            'Mulai Belanja',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: AppConfig.weightBold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.42, // <-- Batas tinggi maksimum scroll keranjang (42% layar)
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _cartItems.length,
                      itemBuilder: (context, index) {
                        final item = _cartItems[index];
                        final double unitPrice =
                            (item['price_gbp'] as num).toDouble();
                        final int qty = item['qty'] as int;
                        final itemSubtotal = _service.formatCurrency(
                          unitPrice * qty,
                          _selectedCurrency,
                          _exchangeRates,
                        );

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: ClipRRect(
                            borderRadius:
                                BorderRadius.circular(AppConfig.radiusSmall),
                            child: Image.network(
                              item['image_url'].toString(),
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 48,
                                height: 48,
                                color: AppConfig.offWhite,
                                child: const Icon(
                                  Icons.shopping_bag_outlined,
                                  color: AppConfig.papayaOrange,
                                ),
                              ),
                            ),
                          ),
                          title: Text(
                            item['name'].toString(),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: AppConfig.weightBold,
                              color: AppConfig.blackText,
                            ),
                          ),
                          subtitle: Text(
                            itemSubtotal,
                            style: const TextStyle(
                              color: AppConfig.papayaOrange,
                              fontWeight: AppConfig.weightBold,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  size: 22,
                                  color: AppConfig.greyText,
                                ),
                                onPressed: () async {
                                  await _updateCartItemQty(index, -1);
                                  setModalState(() {});
                                },
                              ),
                              Text(
                                '$qty',
                                style: const TextStyle(
                                  fontWeight: AppConfig.weightBold,
                                  fontSize: 16,
                                  color: AppConfig.blackText,
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  size: 22,
                                  color: AppConfig.papayaOrange,
                                ),
                                onPressed: () async {
                                  await _updateCartItemQty(index, 1);
                                  setModalState(() {});
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 20, color: AppConfig.borderGrey),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppConfig.greyText,
                          fontWeight: AppConfig.weightSemiBold,
                        ),
                      ),
                      Text(
                        totalFormatted,
                        style: const TextStyle(
                          fontSize: 17, // <-- Ukuran font angka grand total harga
                          fontWeight: AppConfig.weightBlack,
                          color: AppConfig.blackText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // [UI]: Tombol Checkout untuk memproses pembayaran
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConfig.papayaOrange, // <-- Warna background tombol checkout
                        foregroundColor: AppConfig.pureWhite,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppConfig.radiusSmall),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showCheckoutConfirmationDialog();
                      },
                      child: const Text(
                        'Checkout',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: AppConfig.weightBold,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  // [UI]: Dialog konfirmasi checkout pembayaran dan pencetakan blok baru ke rantai Blockchain
  void _showCheckoutConfirmationDialog() {
    String selectedPayment = _paymentMethods.first;
    bool isProcessing = false;

    final String totalFormatted = _service.formatCurrency(
      _totalCartPriceGbp,
      _selectedCurrency,
      _exchangeRates,
    );
    final int totalBlocksToMint = _totalCartQty;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppConfig.pureWhite,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Kelengkungan sudut dialog checkout
            ),
            title: const Text(
              'Konfirmasi Pembayaran',
              style: TextStyle(
                fontSize: 16,
                fontWeight: AppConfig.weightBold,
                color: AppConfig.blackText,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ..._cartItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${item['name']} (x${item['qty']})',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppConfig.blackText,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            _service.formatCurrency(
                              (item['price_gbp'] as num).toDouble() *
                                  (item['qty'] as int),
                              _selectedCurrency,
                              _exchangeRates,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: AppConfig.weightBold,
                              color: AppConfig.blackText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 20, color: AppConfig.borderGrey),
                  const Text(
                    'Metode Pembayaran',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppConfig.greyText,
                      fontWeight: AppConfig.weightSemiBold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: selectedPayment,
                    dropdownColor: AppConfig.pureWhite,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppConfig.blackText,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppConfig.offWhite,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppConfig.radiusSmall),
                        borderSide:
                            const BorderSide(color: AppConfig.borderGrey),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppConfig.radiusSmall),
                        borderSide:
                            const BorderSide(color: AppConfig.borderGrey),
                      ),
                    ),
                    items: _paymentMethods.map((method) {
                      return DropdownMenuItem(
                        value: method,
                        child: Text(method),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedPayment = val);
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppConfig.offWhite,
                      borderRadius:
                          BorderRadius.circular(AppConfig.radiusSmall),
                      border: Border.all(color: AppConfig.borderGrey),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Tagihan',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: AppConfig.weightSemiBold,
                                color: AppConfig.blackText,
                              ),
                            ),
                            Text(
                              totalFormatted,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: AppConfig.weightBlack,
                                color: AppConfig.papayaOrange, // <-- Warna oranye total harga
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Mencetak $totalBlocksToMint sertifikat SHA-256 ke Vault.',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppConfig.greyText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isProcessing ? null : () => Navigator.pop(ctx),
                child: const Text(
                  'Batal',
                  style: TextStyle(color: AppConfig.greyText),
                ),
              ),
              // [FUNGSI]: Eksekusi pencetakan (minting) sertifikat blok ke blockchain Supabase/Hive
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConfig.papayaOrange, // <-- Warna tombol bayar
                  foregroundColor: AppConfig.pureWhite,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                  ),
                ),
                onPressed: isProcessing
                    ? null
                    : () async {
                        setDialogState(() => isProcessing = true);

                        final error =
                            await _service.processCheckoutToBlockchain(
                          userId: _currentUser['user_id'] ?? '',
                          username: _currentUser['username'] ?? 'McLaren_fan',
                          cartItems:
                              List<Map<String, dynamic>>.from(_cartItems),
                          paymentMethod: selectedPayment,
                        );

                        if (!mounted || !ctx.mounted) return;
                        Navigator.pop(ctx);

                        if (error == null) {
                          setState(() => _cartItems.clear());
                          await _loadBlockchainLedger();
                          _showPaymentSuccessDialog(
                            totalPaid: totalFormatted,
                            paymentMethod: selectedPayment,
                            totalBlocksMinted: totalBlocksToMint,
                          );
                        } else {
                          _showSnackBar(error, isError: true);
                        }
                      },
                child: Text(
                  isProcessing ? 'Memproses...' : 'Bayar',
                  style: const TextStyle(fontWeight: AppConfig.weightBold),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // [UI]: Dialog notifikasi status pembayaran sukses dan konfirmasi pencetakan blok sertifikat
  void _showPaymentSuccessDialog({
    required String totalPaid,
    required String paymentMethod,
    required int totalBlocksMinted,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConfig.pureWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Kelengkungan sudut dialog sukses
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle,
              color: AppConfig.success,
              size: 52,
            ),
            const SizedBox(height: 10),
            const Text(
              'Pembayaran Berhasil',
              style: TextStyle(
                fontSize: 16,
                fontWeight: AppConfig.weightBold,
                color: AppConfig.blackText,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$totalBlocksMinted sertifikat disimpan ke Vault.',
              style: const TextStyle(fontSize: 12, color: AppConfig.greyText),
            ),
            const Divider(height: 20, color: AppConfig.borderGrey),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Metode',
                  style: TextStyle(fontSize: 12, color: AppConfig.greyText),
                ),
                Text(
                  paymentMethod,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: AppConfig.weightSemiBold,
                    color: AppConfig.blackText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total',
                  style: TextStyle(fontSize: 12, color: AppConfig.greyText),
                ),
                Text(
                  totalPaid,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: AppConfig.weightBold,
                    color: AppConfig.papayaOrange,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Tutup',
              style: TextStyle(color: AppConfig.greyText),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConfig.papayaOrange, // <-- Warna tombol lihat vault
              foregroundColor: AppConfig.pureWhite,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _tabController.animateTo(1);
            },
            child: const Text(
              'Lihat Vault',
              style: TextStyle(fontWeight: AppConfig.weightBold),
            ),
          ),
        ],
      ),
    );
  }

  // [FUNGSI]: Simulasi tampering manipulasi teks data blok untuk menguji deteksi pelanggaran integritas hash
  Future<void> _showTamperDialog(Map<String, dynamic> block) async {
    final controller = TextEditingController(
      text: block['item_name'].toString(),
    );
    final int blockIndex = block['block_index'] as int;
    final String userId = _currentUser['user_id'] ?? '';

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConfig.pureWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Kelengkungan sudut dialog edit blok
        ),
        title: Text(
          'Edit Data Blok #$blockIndex',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: AppConfig.weightBold,
            color: AppConfig.blackText,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mengubah nama produk akan mengubah hash blok ini secara real-time. Kembalikan ke teks awal untuk memulihkan rantai.',
              style: TextStyle(fontSize: 12, color: AppConfig.greyText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              style: const TextStyle(fontSize: 13, color: AppConfig.blackText),
              decoration: InputDecoration(
                labelText: 'Nama Produk',
                labelStyle: const TextStyle(color: AppConfig.greyText),
                filled: true,
                fillColor: AppConfig.offWhite,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                  borderSide: const BorderSide(color: AppConfig.borderGrey),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppConfig.greyText),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConfig.error, // <-- Warna merah tombol simpan manipulasi data
              foregroundColor: AppConfig.pureWhite,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await _service.tamperBlockItemName(
                userId: userId,
                blockIndex: blockIndex,
                newItemName: controller.text,
              );
              await _loadBlockchainLedger();
              _showSnackBar('Data Blok #$blockIndex diubah');
            },
            child: const Text(
              'Simpan',
              style: TextStyle(fontWeight: AppConfig.weightBold),
            ),
          ),
        ],
      ),
    );
  }

  // [UI]: SnackBar status feedback aksi belanja & blockchain
  void _showSnackBar(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2), // <-- Durasi tampil popup snackbar store/vault
        backgroundColor: isError ? AppConfig.error : AppConfig.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // [UI]: Container utama dengan TabBar pemisah Store dan Vault
    return Container(
      color: AppConfig.pureWhite,
      child: Column(
        children: [
          // [UI]: Header TabBar dengan garis indikator oranye papaya
          Container(
            decoration: const BoxDecoration(
              color: AppConfig.pureWhite,
              border: Border(bottom: BorderSide(color: AppConfig.borderGrey)),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppConfig.papayaOrange, // <-- Warna garis aktif indikator Tab
              indicatorWeight: 2.5,
              labelColor: AppConfig.papayaOrange,
              unselectedLabelColor: AppConfig.greyText,
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: AppConfig.weightBold,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: AppConfig.weightSemiBold,
              ),
              tabs: [
                const Tab(text: 'Store'),
                Tab(text: 'Vault (${_verifiedBlocks.length})'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildStoreTab(),
                _buildBlockchainVaultTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // [UI]: Tab Store: kolom pencarian, pilihan mata uang, ikon keranjang, filter kategori, dan katalog barang
  Widget _buildStoreTab() {
    final bool hasItemsInCart = _cartItems.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              // [UI]: Kolom pencarian merchandise
              Expanded(
                child: TextField(
                  onChanged: (value) => setState(() => _searchQuery = value),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppConfig.blackText,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Cari merchandise...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: AppConfig.greyText,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 20,
                      color: AppConfig.papayaOrange,
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: AppConfig.offWhite,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppConfig.radiusMedium), // <-- Radius lengkungan sudut kolom pencarian
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // [UI]: Dropdown konversi mata uang (GBP/IDR/USD/EUR)
              Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppConfig.offWhite,
                  borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                  border: Border.all(color: AppConfig.borderGrey),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCurrency,
                    dropdownColor: AppConfig.pureWhite,
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: AppConfig.papayaOrange,
                    ),
                    style: const TextStyle(
                      color: AppConfig.blackText,
                      fontWeight: AppConfig.weightBold,
                      fontSize: 12,
                    ),
                    items: _currencies.map((curr) {
                      return DropdownMenuItem(
                        value: curr,
                        child: Text(curr),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedCurrency = val);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // [UI]: Badge counter keranjang belanja
              InkWell(
                onTap: _showCartBottomSheet,
                borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: hasItemsInCart
                        ? AppConfig.lightOrange
                        : AppConfig.offWhite,
                    borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                    border: Border.all(
                      color: hasItemsInCart
                          ? AppConfig.papayaOrange
                          : AppConfig.borderGrey,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 18,
                        color: hasItemsInCart
                            ? AppConfig.papayaOrange
                            : AppConfig.blackText,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$_totalCartQty',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: AppConfig.weightBold,
                          color: hasItemsInCart
                              ? AppConfig.papayaOrange
                              : AppConfig.blackText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // [UI]: Deretan filter kategori merchandise F1
        SizedBox(
          height: 38,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = _categories[index];
              final isSelected = _selectedCategory == category;
              return ChoiceChip(
                label: Text(category),
                selected: isSelected,
                showCheckmark: false,
                backgroundColor: AppConfig.offWhite,
                selectedColor: AppConfig.papayaOrange, // <-- Warna latar oranye chip saat terpilih
                side: BorderSide(
                  color: isSelected
                      ? AppConfig.papayaOrange
                      : AppConfig.borderGrey,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                ),
                labelStyle: TextStyle(
                  color:
                      isSelected ? AppConfig.pureWhite : AppConfig.blackText,
                  fontWeight: AppConfig.weightSemiBold,
                  fontSize: 12,
                ),
                onSelected: (_) {
                  setState(() => _selectedCategory = category);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // [UI]: Daftar kartu produk merchandise
        Expanded(
          child: _isLoadingStore
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppConfig.papayaOrange,
                  ),
                )
              : _filteredMerchandise.isEmpty
                  ? const Center(
                      child: Text(
                        'Produk tidak ditemukan',
                        style: TextStyle(color: AppConfig.greyText),
                      ),
                    )
                  : RefreshIndicator(
                      color: AppConfig.papayaOrange,
                      onRefresh: _loadStoreData,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: _filteredMerchandise.length,
                        itemBuilder: (context, index) {
                          final item = _filteredMerchandise[index];
                          final priceGbp =
                              (item['price_gbp'] as num).toDouble();
                          final formattedPrice = _service.formatCurrency(
                            priceGbp,
                            _selectedCurrency,
                            _exchangeRates,
                          );

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: AppConfig.pureWhite,
                              borderRadius: BorderRadius.circular(
                                AppConfig.radiusLarge, // <-- Kelengkungan sudut kartu produk
                              ),
                              border: Border.all(color: AppConfig.borderGrey),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(
                                AppConfig.radiusLarge,
                              ),
                              onTap: () => _showProductDetailDialog(item),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        AppConfig.radiusMedium,
                                      ),
                                      child: Image.network(
                                        item['image_url'].toString(),
                                        width: 84,
                                        height: 84,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          width: 84,
                                          height: 84,
                                          color: AppConfig.offWhite,
                                          child: const Icon(
                                            Icons.shopping_bag_outlined,
                                            color: AppConfig.papayaOrange,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppConfig.lightOrange,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              item['category'].toString(),
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: AppConfig.papayaOrange,
                                                fontWeight:
                                                    AppConfig.weightBold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            item['name'].toString(),
                                            style: const TextStyle(
                                              fontWeight: AppConfig.weightBold,
                                              fontSize: 14,
                                              color: AppConfig.blackText,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            formattedPrice,
                                            style: const TextStyle(
                                              color: AppConfig.papayaOrange,
                                              fontSize: 15, // <-- Ukuran teks harga produk
                                              fontWeight: AppConfig.weightBlack,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(
                                                flex: 2,
                                                child: SizedBox(
                                                  height: 36,
                                                  child: OutlinedButton(
                                                    style: OutlinedButton
                                                        .styleFrom(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 8,
                                                      ),
                                                      foregroundColor: AppConfig
                                                          .papayaOrange,
                                                      side: const BorderSide(
                                                        color: AppConfig
                                                            .papayaOrange,
                                                      ),
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(
                                                          AppConfig.radiusSmall,
                                                        ),
                                                      ),
                                                    ),
                                                    onPressed: () =>
                                                        _showProductDetailDialog(
                                                      item,
                                                    ),
                                                    child: const Text(
                                                      'Detail',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: AppConfig
                                                            .weightSemiBold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                flex: 3,
                                                child: SizedBox(
                                                  height: 36,
                                                  child: ElevatedButton.icon(
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 8,
                                                      ),
                                                      backgroundColor: AppConfig
                                                          .papayaOrange, // <-- Warna latar oranye tombol tambah
                                                      foregroundColor:
                                                          AppConfig.pureWhite,
                                                      elevation: 0,
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(
                                                          AppConfig.radiusSmall,
                                                        ),
                                                      ),
                                                    ),
                                                    onPressed: () =>
                                                        _addToCart(item),
                                                    icon: const Icon(
                                                      Icons.add_shopping_cart,
                                                      size: 14,
                                                    ),
                                                    label: const Text(
                                                      '+ Keranjang',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontWeight: AppConfig
                                                            .weightBold,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  // [UI]: Tab Vault: visualisasi rantai blockchain dan status verifikasi keaslian hash
  Widget _buildBlockchainVaultTab() {
    final bool isAllChainValid =
        _verifiedBlocks.every((b) => b['is_valid'] == true);

    final Color statusColor = _verifiedBlocks.isEmpty
        ? AppConfig.greyText
        : isAllChainValid
            ? AppConfig.success
            : AppConfig.error;

    return Column(
      children: [
        // [UI]: Banner status validitas rantai blockchain (hijau jika valid, merah jika rusak)
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _verifiedBlocks.isEmpty
                ? AppConfig.offWhite
                : statusColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppConfig.radiusMedium), // <-- Radius lengkungan sudut banner status
            border: Border.all(
              color: _verifiedBlocks.isEmpty
                  ? AppConfig.borderGrey
                  : statusColor.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              Icon(
                _verifiedBlocks.isEmpty
                    ? Icons.link_off
                    : isAllChainValid
                        ? Icons.verified_user_outlined
                        : Icons.gpp_bad_outlined,
                size: 22,
                color: statusColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _verifiedBlocks.isEmpty
                          ? 'Vault Kosong'
                          : isAllChainValid
                              ? 'Rantai Blockchain Valid'
                              : 'Rantai Blockchain Rusak!',
                      style: TextStyle(
                        fontWeight: AppConfig.weightBold,
                        fontSize: 13,
                        color: _verifiedBlocks.isEmpty
                            ? AppConfig.blackText
                            : statusColor,
                      ),
                    ),
                    Text(
                      _verifiedBlocks.isEmpty
                          ? 'Sertifikat produk yang dibeli akan tampil di sini.'
                          : isAllChainValid
                              ? 'Seluruh hash blok cocok dan terverifikasi.'
                              : 'Terdeteksi perubahan hash akibat manipulasi data.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppConfig.greyText,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _loadBlockchainLedger,
                icon: const Icon(
                  Icons.refresh,
                  size: 20,
                  color: AppConfig.papayaOrange,
                ),
              ),
            ],
          ),
        ),
        // [UI]: Daftar blok sertifikat kepemilikan yang saling terhubung
        Expanded(
          child: _isLoadingLedger
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppConfig.papayaOrange,
                  ),
                )
              : _verifiedBlocks.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada sertifikat di Vault',
                        style: TextStyle(color: AppConfig.greyText),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                      itemCount: _verifiedBlocks.length,
                      itemBuilder: (context, index) {
                        final block = _verifiedBlocks[index];
                        final bool isValid = block['is_valid'] as bool;
                        final bool isDataTampered =
                            block['is_data_tampered'] as bool;
                        final bool isPrevMismatch =
                            block['is_prev_link_mismatch'] as bool;
                        final int blockIdx = block['block_index'] as int;

                        final String liveCurrHash =
                            block['live_current_hash'].toString();
                        final String storedPrevHash =
                            block['previous_hash'].toString();

                        return Column(
                          children: [
                            // [UI]: Indikator rantai penghubung antar blok
                            if (index > 0)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      isValid ? Icons.link : Icons.link_off,
                                      color: isValid
                                          ? AppConfig.success
                                          : AppConfig.error,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isValid ? 'Terhubung' : 'Rantai Putus',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: isValid
                                            ? AppConfig.success
                                            : AppConfig.error,
                                        fontWeight: AppConfig.weightBold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            // [UI]: Kartu detail blok blockchain
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppConfig.pureWhite,
                                borderRadius: BorderRadius.circular(
                                  AppConfig.radiusLarge, // <-- Kelengkungan sudut kartu blok
                                ),
                                border: Border.all(
                                  color: isValid
                                      ? AppConfig.borderGrey
                                      : AppConfig.error,
                                  width: isValid ? 1 : 1.5,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isValid
                                                  ? AppConfig.lightOrange
                                                  : AppConfig.error
                                                      .withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              blockIdx == 1
                                                  ? 'BLOK #1 • GENESIS'
                                                  : 'BLOK #$blockIdx',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight:
                                                    AppConfig.weightBold,
                                                color: isValid
                                                    ? AppConfig.papayaOrange
                                                    : AppConfig.error,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Icon(
                                            isValid
                                                ? Icons.check_circle
                                                : Icons.error,
                                            color: isValid
                                                ? AppConfig.success
                                                : AppConfig.error,
                                            size: 16,
                                          ),
                                        ],
                                      ),
                                      // [UI]: Tombol uji manipulasi data blok
                                      InkWell(
                                        onTap: () => _showTamperDialog(block),
                                        borderRadius: BorderRadius.circular(6),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.edit_outlined,
                                                size: 13,
                                                color: AppConfig.greyText,
                                              ),
                                              SizedBox(width: 3),
                                              Text(
                                                'Uji Edit',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: AppConfig.greyText,
                                                  fontWeight:
                                                      AppConfig.weightSemiBold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    block['item_name'].toString(),
                                    style: const TextStyle(
                                      fontWeight: AppConfig.weightBold,
                                      fontSize: 13.5,
                                      color: AppConfig.blackText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    block['timestamp'].toString(),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppConfig.greyText,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  // [UI]: Hash blok sebelumnya (Previous Hash)
                                  _buildHashRow(
                                    'PREV',
                                    storedPrevHash,
                                    isPrevMismatch
                                        ? AppConfig.error
                                        : AppConfig.greyText,
                                  ),
                                  const SizedBox(height: 4),
                                  // [UI]: Hash blok saat ini (Current Hash)
                                  _buildHashRow(
                                    'CURR',
                                    liveCurrHash,
                                    isDataTampered
                                        ? AppConfig.error
                                        : AppConfig.success,
                                  ),
                                  if (!isValid) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            AppConfig.error.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(
                                          AppConfig.radiusSmall,
                                        ),
                                      ),
                                      child: Text(
                                        block['error_reason'].toString(),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppConfig.error,
                                          fontWeight: AppConfig.weightSemiBold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
        ),
      ],
    );
  }

  // [UI]: Baris visualisasi kode hash SHA-256 dalam font monospace
  Widget _buildHashRow(String label, String hashValue, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppConfig.offWhite,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: AppConfig.weightBold,
                color: AppConfig.greyText,
              ),
            ),
          ),
          Expanded(
            child: Text(
              hashValue,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontFamily: 'monospace', // <-- Tipe font monospace untuk kriptografi hash
                color: valueColor,
                fontWeight: AppConfig.weightSemiBold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
