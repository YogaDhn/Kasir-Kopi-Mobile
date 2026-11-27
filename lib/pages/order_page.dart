import 'package:material_ui/material_ui.dart';
import 'package:uas_pmobile/models/menu_item.dart';
import 'package:uas_pmobile/models/order_item.dart';
import 'package:uas_pmobile/pages/checkout_page.dart';
import 'package:uas_pmobile/theme/app_theme.dart';
import 'package:uas_pmobile/widgets/neo_badge.dart';
import 'package:uas_pmobile/widgets/neo_button.dart';
import 'package:uas_pmobile/widgets/neo_card.dart';
import 'package:uas_pmobile/widgets/neo_empty_state.dart';

class OrderPage extends StatefulWidget {
  final List<MenuItem> menuList;

  const OrderPage({super.key, required this.menuList});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  late final Map<String, int> _quantities;
  String _selectedFilter = 'semua';

  @override
  void initState() {
    super.initState();
    _quantities = {for (final item in widget.menuList) item.id: 0};
  }

  int get _totalItems =>
      _quantities.values.fold(0, (sum, count) => sum + count);

  int get _totalPrice {
    int total = 0;
    for (final menu in widget.menuList) {
      final int qty = _quantities[menu.id] ?? 0;
      total += menu.harga * qty;
    }
    return total;
  }

  List<MenuItem> get _filteredList {
    if (_selectedFilter == 'minuman') {
      return widget.menuList.where((m) => m.isMinuman).toList();
    } else if (_selectedFilter == 'makanan') {
      return widget.menuList.where((m) => m.isMakanan).toList();
    }
    return widget.menuList;
  }

  void _increment(String id) {
    setState(() {
      _quantities[id] = (_quantities[id] ?? 0) + 1;
    });
  }

  void _decrement(String id) {
    final int current = _quantities[id] ?? 0;
    if (current > 0) {
      setState(() {
        _quantities[id] = current - 1;
      });
    }
  }

  void _resetOrder() {
    setState(() {
      for (final key in _quantities.keys) {
        _quantities[key] = 0;
      }
    });
  }

  Future<void> _proceedToCheckout() async {
    final List<OrderItem> selected = [];
    for (final menu in widget.menuList) {
      final int qty = _quantities[menu.id] ?? 0;
      if (qty > 0) {
        selected.add(OrderItem(menu: menu, jumlah: qty));
      }
    }

    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Pilih minimal 1 item menu untuk dipesan.',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: AppColors.borderDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: AppColors.borderDark, width: 2.0),
          ),
        ),
      );
      return;
    }

    final dynamic success = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutPage(orderItems: selected),
      ),
    );

    if (success == true && mounted) {
      _resetOrder();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Transaksi selesai dan disimpan ke riwayat.',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textMain,
            ),
          ),
          backgroundColor: AppColors.secondaryYellow,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: AppColors.borderDark, width: 2.0),
          ),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.menuList.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Pesanan Baru'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2.5),
            child: Container(color: AppColors.borderDark, height: 2.5),
          ),
        ),
        body: NeoEmptyState(
          title: 'Belum Ada Data Menu',
          message:
              'Menu warung kopi belum tersedia. Silakan tambahkan menu terlebih dahulu di halaman utama.',
          actionLabel: 'Kembali ke Menu',
          onAction: () => Navigator.pop(context),
        ),
      );
    }

    final filtered = _filteredList;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan Baru'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_totalItems > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: GestureDetector(
                  onTap: _resetOrder,
                  child: const NeoBadge(
                    label: 'Reset',
                    backgroundColor: AppColors.primaryCoral,
                    icon: Icons.refresh,
                  ),
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2.5),
          child: Container(color: AppColors.borderDark, height: 2.5),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                _buildFilterChip('semua', 'Semua (${widget.menuList.length})'),
                const SizedBox(width: 8),
                _buildFilterChip(
                  'minuman',
                  'Minuman (${widget.menuList.where((m) => m.isMinuman).length})',
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  'makanan',
                  'Makanan (${widget.menuList.where((m) => m.isMakanan).length})',
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'Tidak ada menu dalam kategori ini.',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 116),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 224,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final MenuItem item = filtered[index];
                      final int qty = _quantities[item.id] ?? 0;
                      final int itemSubtotal = item.harga * qty;
                      final bool isMakanan = item.isMakanan;
                      final Color categoryColor = isMakanan
                          ? AppColors.primaryCoral
                          : AppColors.secondaryYellow;

                      return NeoCard(
                        padding: const EdgeInsets.all(10),
                        color: qty > 0
                            ? AppColors.surfaceCardAlt
                            : AppColors.surfaceCard,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: categoryColor,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.borderDark,
                                      width: 2.0,
                                    ),
                                  ),
                                  child: Icon(
                                    isMakanan
                                        ? Icons.restaurant
                                        : Icons.local_cafe,
                                    size: 18,
                                    color: AppColors.textMain,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: NeoBadge(
                                    label: isMakanan ? 'Makanan' : 'Minuman',
                                    backgroundColor: categoryColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.nama,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMain,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppFormatters.rupiah(item.harga),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                            ),
                            if (qty > 0) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Sub: ${AppFormatters.rupiah(itemSubtotal)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ],
                            const Spacer(),
                            Row(
                              children: [
                                _buildStepperButton(
                                  icon: Icons.remove,
                                  color: qty > 0
                                      ? AppColors.surfaceCard
                                      : const Color(0xFFE5E7EB),
                                  onTap: qty > 0
                                      ? () => _decrement(item.id)
                                      : null,
                                ),
                                Expanded(
                                  child: Container(
                                    height: 34,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 6),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: qty > 0
                                          ? AppColors.secondaryYellow
                                          : AppColors.surfaceCard,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.borderDark,
                                        width: 2.0,
                                      ),
                                    ),
                                    child: Text(
                                      '$qty',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textMain,
                                      ),
                                    ),
                                  ),
                                ),
                                _buildStepperButton(
                                  icon: Icons.add,
                                  color: AppColors.accentTeal,
                                  onTap: () => _increment(item.id),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: AppColors.surfaceCard,
          border: Border(
            top: BorderSide(color: AppColors.borderDark, width: 2.5),
          ),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_totalItems Item Dipilih',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        AppFormatters.rupiah(_totalPrice),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textMain,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              NeoButton(
                label: 'Ringkasan Bayar',
                icon: Icons.arrow_forward,
                backgroundColor: _totalItems > 0
                    ? AppColors.accentTeal
                    : const Color(0xFFE5E7EB),
                onPressed: _totalItems > 0 ? _proceedToCheckout : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final bool isSelected = _selectedFilter == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = value;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.secondaryYellow : AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.borderDark, width: 2.0),
            boxShadow: [
              if (isSelected)
                const BoxShadow(
                  color: AppColors.borderDark,
                  offset: Offset(2, 2),
                  blurRadius: 0,
                ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: AppColors.textMain,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepperButton({
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.borderDark, width: 2.0),
          boxShadow: [
            if (onTap != null)
              const BoxShadow(
                color: AppColors.borderDark,
                offset: Offset(2, 2),
                blurRadius: 0,
              ),
          ],
        ),
        child: Icon(icon, size: 18, color: AppColors.textMain),
      ),
    );
  }
}