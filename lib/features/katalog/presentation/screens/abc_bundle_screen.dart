import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:intl/intl.dart';
import '../../../../app/di/injection.dart';
import '../../../../shared/widgets/main_drawer.dart';
import '../../../../shared/utils/currency_formatter.dart';
import '../../data/models/product_model.dart';
import '../stores/abc_store.dart';
import '../stores/product_store.dart';
import '../../../pos/presentation/stores/pos_store.dart';
import '../../../pos/presentation/screens/pos_screen.dart';

class ABCBundleScreen extends StatefulWidget {
  const ABCBundleScreen({super.key});

  @override
  State<ABCBundleScreen> createState() => _ABCBundleScreenState();
}

class _ABCBundleScreenState extends State<ABCBundleScreen> {
  final _abcStore = sl<ABCStore>();
  final _productStore = sl<ProductStore>();

  bool _showQualificationList = false;

  @override
  void initState() {
    super.initState();
    if (_abcStore.bundle == null && !_abcStore.isCustomBundle) {
      _abcStore.generateBundles();
    }
    if (_productStore.products.isEmpty) {
      _productStore.fetchProducts();
    }
  }

  // ==========================================================
  // LOGIKA KUALIFIKASI STOK PRODUK
  // ==========================================================

  int get _activeThreshold {
    final qualified = _productStore.products.where((p) {
      final profit = p.sellPrice - p.buyPrice;
      return p.stockQuantity > 0 && profit > 0;
    }).toList();

    final hasDefaultFast = qualified.any((p) => p.stockQuantity >= 30);
    final hasDefaultSlow =
        qualified.any((p) => p.stockQuantity > 0 && p.stockQuantity < 30);

    if (hasDefaultFast && hasDefaultSlow) return 30;

    if (qualified.length >= 2) {
      final stocks = qualified.map((p) => p.stockQuantity).toList()..sort();
      final mid = stocks.length ~/ 2;
      return stocks[mid] < 2 ? 2 : stocks[mid];
    }
    return 30;
  }

  bool get _isDynamicThreshold {
    final qualified = _productStore.products.where((p) {
      final profit = p.sellPrice - p.buyPrice;
      return p.stockQuantity > 0 && profit > 0;
    }).toList();

    final hasDefaultFast = qualified.any((p) => p.stockQuantity >= 30);
    final hasDefaultSlow =
        qualified.any((p) => p.stockQuantity > 0 && p.stockQuantity < 30);

    return !(hasDefaultFast && hasDefaultSlow) && qualified.length >= 2;
  }

  List<ProductModel> get _qualifiedFast {
    final threshold = _activeThreshold;
    return _productStore.products
        .where(
            (p) => p.stockQuantity >= threshold && (p.sellPrice - p.buyPrice) > 0)
        .toList();
  }

  List<ProductModel> get _qualifiedSlow {
    final threshold = _activeThreshold;
    return _productStore.products
        .where((p) =>
            p.stockQuantity > 0 &&
            p.stockQuantity < threshold &&
            (p.sellPrice - p.buyPrice) > 0)
        .toList();
  }

  List<ProductModel> get _disqualifiedProducts {
    return _productStore.products
        .where((p) => p.stockQuantity <= 0 || (p.sellPrice - p.buyPrice) <= 0)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Smart Optimasi Promo (ABC)',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFF1E1B4B),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Custom Bundle (Korelasi)',
            onPressed: _openCustomBundleModal,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reset ke Default ABC',
            onPressed: () {
              _abcStore.generateBundles(resetCustom: true);
              _productStore.fetchProducts();
            },
          ),
        ],
      ),
      drawer: const MainDrawer(
        currentRoute: 'abc',
      ),
      body: Observer(
        builder: (_) {
          final currentBundle = _abcStore.activeBundle;
          final isCustom = _abcStore.isCustomBundle;

          if (_abcStore.isLoading && currentBundle == null) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text(
                    '🐝 Lebah sedang mencari solusi swarming...',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await Future.wait([
                _abcStore.generateBundles(resetCustom: true),
                _productStore.fetchProducts(),
              ]);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // HEADER INTELLIGENCE SWARM ENGINE
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.grey.shade200,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                '🐝',
                                style: TextStyle(fontSize: 20),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Intelligence Swarm Engine',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'Modul Optimasi Paket Promo & Custom Bundle',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.amber,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Algoritma Artificial Bee Colony (ABC) berjalan otomatis mengikuti stok tersedia, atau racik pasangan manual lewat Custom Bundle.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1E1B4B),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.refresh,
                                size: 18,
                              ),
                              label: Text(
                                _abcStore.isLoading
                                    ? 'Lebah Mencari Solusi...'
                                    : 'Regenerasi Default ABC',
                              ),
                              onPressed: _abcStore.isLoading
                                  ? null
                                  : () => _abcStore.generateBundles(
                                        resetCustom: true,
                                      ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF1E1B4B),
                                side: const BorderSide(
                                  color: Color(0xFF1E1B4B),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.edit_note_rounded,
                                size: 20,
                              ),
                              label: const Text('Custom Bundle (Korelasi)'),
                              onPressed: _openCustomBundleModal,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // PANEL KUALIFIKASI PRODUK BERDASARKAN STOK TERSEDIA
                  _buildQualificationCard(),

                  const SizedBox(height: 16),

                  // ERROR MESSAGE
                  if (_abcStore.errorMessage != null &&
                      _abcStore.errorMessage!.isNotEmpty &&
                      !isCustom)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.red.shade200,
                        ),
                      ),
                      child: Text(
                        _abcStore.errorMessage!,
                        style: TextStyle(
                          color: Colors.red.shade800,
                          fontSize: 12,
                        ),
                      ),
                    ),

                  if (currentBundle != null) ...[
                    // KOMBINASI PRODUK
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.grey.shade200,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  isCustom
                                      ? 'KOMBINASI CUSTOM BUNDLE (MANUAL)'
                                      : 'KOMBINASI PRODUK HASIL SWARM INTELLIGENCE',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                              if (isCustom)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.indigo.shade100,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'CUSTOM AKTIF',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1E1B4B),
                                    ),
                                  ),
                                ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // PRODUK PERTAMA
                          _buildProductCard(
                            title: isCustom
                                ? 'PRODUK 1 (CUSTOM)'
                                : 'PRODUK PENOPANG',
                            badge: isCustom ? 'PILIHAN 1' : 'FAST MOVING',
                            badgeColor: Colors.green,
                            productName:
                                currentBundle.fastProduct?.productName ?? '-',
                            sellPrice:
                                currentBundle.fastProduct?.sellPrice ?? 0,
                            stock: currentBundle.fastProduct?.stock ?? 0,
                          ),

                          const SizedBox(height: 12),

                          // PRODUK KEDUA
                          _buildProductCard(
                            title: isCustom
                                ? 'PRODUK 2 (CUSTOM)'
                                : 'PRODUK CUCI GUDANG',
                            badge: isCustom ? 'PILIHAN 2' : 'SLOW MOVING',
                            badgeColor: Colors.amber.shade800,
                            productName:
                                currentBundle.slowProduct?.productName ?? '-',
                            sellPrice:
                                currentBundle.slowProduct?.sellPrice ?? 0,
                            stock: currentBundle.slowProduct?.stock ?? 0,
                          ),

                          const SizedBox(height: 16),

                          // RINCIAN KALKULASI HARGA
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color:
                                  Colors.indigo.shade50.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.indigo.shade100,
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Total Harga Normal Kedua Produk:',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      CurrencyFormatter.format(
                                        currentBundle.normalPrice,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Potongan Diskon Paket (${currentBundle.discountRate}):',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '- ${CurrencyFormatter.format(currentBundle.discountAmount)}',
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 16),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Harga Bundling Promo Kasir:',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      CurrencyFormatter.format(
                                        currentBundle.promoPrice,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.indigo,
                                        fontSize: 16,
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

                    const SizedBox(height: 16),

                    // ANALISIS FITNESS DISKON
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.grey.shade200,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'ANALISIS FITNES DISKON',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.indigo.shade50,
                                  Colors.purple.shade50,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.indigo.shade100,
                              ),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'ESTIMASI MARGIN KEUNTUNGAN',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.indigo,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  CurrencyFormatter.format(
                                    currentBundle.estimatedProfit,
                                  ),
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: currentBundle.estimatedProfit > 0
                                        ? Colors.indigo.shade900
                                        : Colors.red.shade700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Builder(builder: (_) {
                                  final fastStock =
                                      currentBundle.fastProduct?.stock ?? 0;
                                  final slowStock =
                                      currentBundle.slowProduct?.stock ?? 0;
                                  final maxPaket = fastStock < slowStock
                                      ? fastStock
                                      : slowStock;
                                  final marginPct = currentBundle.promoPrice > 0
                                      ? (currentBundle.estimatedProfit /
                                              currentBundle.promoPrice) *
                                          100
                                      : 0.0;

                                  return Text(
                                    'Margin: ${marginPct.toStringAsFixed(1)}% · Maksimal Paket: $maxPaket Paket',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _applyActiveBundleToPOS,
                            child: const Text(
                              'Terapkan Paket Ke Kasir (POS) →',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ==========================================================
  // TERAPKAN BUNDLE AKTIF KE KASIR POS & BUKA SCREEN POS
  // ==========================================================

  Future<void> _applyActiveBundleToPOS() async {
    final bundleToApply = _abcStore.activeBundle;
    if (bundleToApply == null) return;

    if (_productStore.products.isEmpty) {
      await _productStore.fetchProducts();
    }

    final posStore = sl<PosStore>();
    final success = posStore.applyABCBundle(
      bundleToApply,
      _productStore.products,
    );

    if (!mounted) return;

    if (success) {
      final fastName = bundleToApply.fastProduct?.productName ?? '';
      final slowName = bundleToApply.slowProduct?.productName ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Paket "$fastName + $slowName" berhasil diterapkan ke Kasir POS!',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const PosScreen(skipInitialCartReset: true),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            posStore.errorMessage ??
                'Gagal menerapkan paket ke kasir. Pastikan stok produk mencukupi.',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  // ==========================================================
  // MODAL EDIT PRODUCT CORRELATION / CUSTOM BUNDLE
  // ==========================================================

  String _formatRibuan(double value) {
    if (value <= 0) return '';
    return NumberFormat('#,##0', 'id_ID').format(value.round());
  }

  double _parseRibuan(String text) {
    final digitsOnly = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return 0;
    return double.tryParse(digitsOnly) ?? 0;
  }

  void _openCustomBundleModal() {
    ProductModel? tempA = _abcStore.customProductA;
    ProductModel? tempB = _abcStore.customProductB;
    double tempPromoPrice = _abcStore.customPromoPrice;
    String searchQuery = '';
    final priceController = TextEditingController(
      text: _formatRibuan(tempPromoPrice),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredProducts = _productStore.products.where((p) {
              if (searchQuery.trim().isEmpty) return true;
              final q = searchQuery.toLowerCase();
              return p.productName.toLowerCase().contains(q) ||
                  p.sku.toLowerCase().contains(q);
            }).toList();

            final bool canCalc = tempA != null && tempB != null;
            final double normalTotal =
                canCalc ? (tempA!.sellPrice + tempB!.sellPrice) : 0;
            final double costTotal =
                canCalc ? (tempA!.buyPrice + tempB!.buyPrice) : 0;
            final double discountAmt = canCalc
                ? ((normalTotal - tempPromoPrice) > 0
                    ? (normalTotal - tempPromoPrice)
                    : 0)
                : 0;
            final double discountPct =
                normalTotal > 0 ? (discountAmt / normalTotal) * 100 : 0;
            final double netProfit = canCalc ? (tempPromoPrice - costTotal) : 0;
            final double marginPct =
                tempPromoPrice > 0 ? (netProfit / tempPromoPrice) * 100 : 0;
            final double roiPct =
                costTotal > 0 ? (netProfit / costTotal) * 100 : 0;
            final int maxStock = canCalc
                ? (tempA!.stockQuantity < tempB!.stockQuantity
                    ? tempA!.stockQuantity
                    : tempB!.stockQuantity)
                : 0;
            final bool canSave =
                canCalc && tempPromoPrice > 0 && netProfit > 0 && maxStock > 0;

            void setPresetDiscount(double pct) {
              if (!canCalc) return;
              final calculated = (normalTotal * (1 - pct / 100)).roundToDouble();
              setModalState(() {
                tempPromoPrice = calculated;
                priceController.text = _formatRibuan(calculated);
              });
            }

            void togglePick(ProductModel product) {
              if (product.stockQuantity <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Stok "${product.productName}" habis, tidak dapat dipilih.'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              setModalState(() {
                if (tempA?.productId == product.productId) {
                  tempA = null;
                  return;
                }
                if (tempB?.productId == product.productId) {
                  tempB = null;
                  return;
                }

                if (tempA == null) {
                  tempA = product;
                } else if (tempB == null) {
                  tempB = product;
                } else {
                  tempB = product;
                }

                if (tempA != null && tempB != null) {
                  final total = tempA!.sellPrice + tempB!.sellPrice;
                  tempPromoPrice = (total * 0.90).roundToDouble();
                  priceController.text = _formatRibuan(tempPromoPrice);
                }
              });
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.90,
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        Row(
                          children: [
                            const Text('🧮', style: TextStyle(fontSize: 20)),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Custom Bundle & Korelasi Produk',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Pilih 2 produk & cek laba bersih real-time',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (tempA != null || tempB != null)
                              TextButton(
                                onPressed: () {
                                  setModalState(() {
                                    tempA = null;
                                    tempB = null;
                                    tempPromoPrice = 0;
                                    priceController.clear();
                                  });
                                },
                                child: const Text(
                                  'Reset',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(modalContext),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        14,
                        16,
                        MediaQuery.of(context).viewInsets.bottom + 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildSelectedSlotCard(
                                  label: 'PRODUK 1',
                                  product: tempA,
                                  badgeColor: Colors.indigo,
                                  onRemove: () => setModalState(() {
                                    tempA = null;
                                  }),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildSelectedSlotCard(
                                  label: 'PRODUK 2',
                                  product: tempB,
                                  badgeColor: Colors.amber.shade800,
                                  onRemove: () => setModalState(() {
                                    tempB = null;
                                  }),
                                ),
                              ),
                            ],
                          ),

                          if (canCalc) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color:
                                    Colors.indigo.shade50.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(14),
                                border:
                                    Border.all(color: Colors.indigo.shade100),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Harga Jual Bundle (Rp)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Row(
                                        children: [5, 10, 15].map((pct) {
                                          return Padding(
                                            padding:
                                                const EdgeInsets.only(left: 4),
                                            child: InkWell(
                                              onTap: () => setPresetDiscount(
                                                  pct.toDouble()),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  border: Border.all(
                                                    color:
                                                        Colors.indigo.shade200,
                                                  ),
                                                ),
                                                child: Text(
                                                  '-$pct%',
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF1E1B4B),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: priceController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      _ThousandsSeparatorInputFormatter(),
                                    ],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Color(0xFF1E1B4B),
                                    ),
                                    decoration: InputDecoration(
                                      filled: true,
                                      fillColor: Colors.white,
                                      prefixText: 'Rp ',
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onChanged: (val) {
                                      setModalState(() {
                                        tempPromoPrice = _parseRibuan(val);
                                      });
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  _buildMetricRow(
                                    'Harga Normal Gabungan:',
                                    CurrencyFormatter.format(normalTotal),
                                  ),
                                  _buildMetricRow(
                                    'Total Modal Pokok (HPP):',
                                    CurrencyFormatter.format(costTotal),
                                  ),
                                  _buildMetricRow(
                                    'Potongan / Hemat Pelanggan:',
                                    '${CurrencyFormatter.format(discountAmt)} (${discountPct.toStringAsFixed(1)}%)',
                                    valueColor: Colors.amber.shade900,
                                  ),
                                  _buildMetricRow(
                                    'Maksimal Paket Tersedia:',
                                    '$maxStock Paket',
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: netProfit > 0
                                          ? Colors.green.shade50
                                          : Colors.red.shade50,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: netProfit > 0
                                            ? Colors.green.shade200
                                            : Colors.red.shade200,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'LABA BERSIH (NET PROFIT)',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: netProfit > 0
                                                    ? Colors.green.shade800
                                                    : Colors.red.shade800,
                                              ),
                                            ),
                                            Text(
                                              CurrencyFormatter.format(
                                                  netProfit),
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: netProfit > 0
                                                    ? Colors.green.shade900
                                                    : Colors.red.shade900,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              'Margin: ${marginPct.toStringAsFixed(1)}%',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: netProfit > 0
                                                    ? Colors.green.shade900
                                                    : Colors.red.shade900,
                                              ),
                                            ),
                                            Text(
                                              'ROI Modal: ${roiPct.toStringAsFixed(1)}%',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey,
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
                          ],

                          const SizedBox(height: 16),

                          TextField(
                            decoration: InputDecoration(
                              hintText: 'Cari nama / SKU produk di katalog...',
                              hintStyle: const TextStyle(fontSize: 12),
                              prefixIcon: const Icon(Icons.search, size: 18),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                            ),
                            onChanged: (val) =>
                                setModalState(() => searchQuery = val),
                          ),

                          const SizedBox(height: 12),

                          ...filteredProducts.map((product) {
                            final isA = tempA?.productId == product.productId;
                            final isB = tempB?.productId == product.productId;
                            final isSelected = isA || isB;
                            final outOfStock = product.stockQuantity <= 0;

                            return Opacity(
                              opacity: outOfStock ? 0.5 : 1.0,
                              child: Card(
                                elevation: 0,
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: isSelected
                                        ? const Color(0xFF1E1B4B)
                                        : Colors.grey.shade200,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                color: isSelected
                                    ? Colors.indigo.shade50.withValues(alpha: 0.4)
                                    : Colors.white,
                                child: ListTile(
                                  onTap: () => togglePick(product),
                                  dense: true,
                                  leading: CircleAvatar(
                                    radius: 15,
                                    backgroundColor: isSelected
                                        ? const Color(0xFF1E1B4B)
                                        : Colors.grey.shade200,
                                    child: Text(
                                      isA ? '1' : (isB ? '2' : '+'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.black87,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    product.productName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${product.sku} · Modal: ${CurrencyFormatter.format(product.buyPrice)} · Stok: ${product.stockQuantity}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  trailing: Text(
                                    CurrencyFormatter.format(product.sellPrice),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Color(0xFF1E1B4B),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Colors.grey.shade200),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade300,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: canSave
                            ? () {
                                _abcStore.setCustomBundle(
                                  productA: tempA!,
                                  productB: tempB!,
                                  promoPrice: tempPromoPrice,
                                );
                                Navigator.pop(modalContext);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Custom Bundle "${tempA!.productName} + ${tempB!.productName}" aktif! Siap digunakan di layar ini maupun tombol Promo ABC di Kasir.',
                                    ),
                                    backgroundColor: Colors.indigo,
                                  ),
                                );
                              }
                            : null,
                        child: Text(
                          canSave
                              ? 'Gunakan Custom Bundle Ini →'
                              : 'Pilih 2 Produk & Pastikan Laba Positif',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSelectedSlotCard({
    required String label,
    required ProductModel? product,
    required Color badgeColor,
    required VoidCallback onRemove,
  }) {
    if (product == null) {
      return Container(
        height: 82,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey.shade300,
            style: BorderStyle.solid,
          ),
        ),
        child: Center(
          child: Text(
            '+ Pilih $label',
            style: const TextStyle(
              fontSize: 11,
              color: Colors.grey,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }

    return Container(
      height: 82,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: badgeColor,
                ),
              ),
              InkWell(
                onTap: onRemove,
                child: const Icon(Icons.close, size: 14, color: Colors.red),
              ),
            ],
          ),
          Text(
            product.productName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${CurrencyFormatter.format(product.sellPrice)} · Stok ${product.stockQuantity}',
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: valueColor ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // KARTU STATUS KUALIFIKASI STOK PRODUK
  // ==========================================================

  Widget _buildQualificationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'STATUS KUALIFIKASI STOK PRODUK',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ambang batas aktif: $_activeThreshold Unit${_isDynamicThreshold ? ' (Dinamis)' : ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF1E1B4B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _showQualificationList = !_showQualificationList;
                  });
                },
                child: Text(
                  _showQualificationList ? 'Sembunyikan ▲' : 'Rincian ▼',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildQualBadgeBox(
                  label: 'Fast-Moving',
                  count: _qualifiedFast.length,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQualBadgeBox(
                  label: 'Slow-Moving',
                  count: _qualifiedSlow.length,
                  color: Colors.amber.shade800,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQualBadgeBox(
                  label: 'Tidak Lolos',
                  count: _disqualifiedProducts.length,
                  color: Colors.red,
                ),
              ),
            ],
          ),
          if (_showQualificationList) ...[
            const Divider(height: 20),
            ..._qualifiedFast.map((p) => _buildQualItemTile(
                  product: p,
                  statusText: 'Lolos (Fast-Moving)',
                  color: Colors.green,
                )),
            ..._qualifiedSlow.map((p) => _buildQualItemTile(
                  product: p,
                  statusText: 'Lolos (Slow-Moving)',
                  color: Colors.amber.shade800,
                )),
            ..._disqualifiedProducts.map((p) => _buildQualItemTile(
                  product: p,
                  statusText: p.stockQuantity <= 0
                      ? 'Stok Habis (0)'
                      : 'Harga ≤ Modal',
                  color: Colors.red,
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildQualBadgeBox({
    required String label,
    required int count,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQualItemTile({
    required ProductModel product,
    required String statusText,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.productName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Stok: ${product.stockQuantity} · Modal: ${CurrencyFormatter.format(product.buyPrice)} · Jual: ${CurrencyFormatter.format(product.sellPrice)}',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              statusText,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // PRODUCT CARD
  // ==========================================================

  Widget _buildProductCard({
    required String title,
    required String badge,
    required Color badgeColor,
    required String productName,
    required double sellPrice,
    required int stock,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            productName,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Harga Jual Normal',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(sellPrice),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Sisa Stok',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey,
                    ),
                  ),
                  Text(
                    '${NumberFormat('#,##0', 'id_ID').format(stock)} Unit',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: badgeColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final number = int.tryParse(digitsOnly) ?? 0;
    final formatted = NumberFormat('#,##0', 'id_ID').format(number);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}