import 'package:material_ui/material_ui.dart';
import 'package:uas_pmobile/models/menu_item.dart' as model;
import 'package:uas_pmobile/models/order_item.dart';
import 'package:uas_pmobile/pages/checkout_page.dart';
import 'package:uas_pmobile/pages/menu_list_page.dart';
import 'package:uas_pmobile/screens/transaction_history_screen.dart';
import 'package:uas_pmobile/services/menu_storage_service.dart';
import 'package:uas_pmobile/theme/app_theme.dart';
import 'package:uas_pmobile/widgets/neo_badge.dart';
import 'package:uas_pmobile/widgets/neo_button.dart';
import 'package:uas_pmobile/widgets/neo_card.dart';
import 'package:uas_pmobile/widgets/neo_empty_state.dart';
import 'package:uas_pmobile/widgets/neo_top_toast.dart';

class OrderPage extends StatefulWidget {
  final List<model.MenuItem> menuList;
  final ValueChanged<List<model.MenuItem>>? onMenuUpdated;

  const OrderPage({
    super.key,
    required this.menuList,
    this.onMenuUpdated,
  });

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  static const List<String> _drinkPresetNotes = [
    'Panas',
    'Es Sedikit',
    'Less Sugar',
    'Extra Kopi',
  ];

  static const List<String> _savoryFoodPresetNotes = [
    'Pedas',
    'Tidak Pedas',
    'Matang',
    'Tanpa Sayur',
  ];

  static const List<String> _sweetFoodPresetNotes = [
    'Kurang Manis',
    'Ekstra Manis',
    'Ekstra Topping',
    'Tanpa Es Krim',
  ];

  static const List<String> _sweetKeywords = [
    'cake',
    'brownies',
    'croissant',
    'waffle',
    'toast',
    'pudding',
    'tiramisu',
    'donat',
    'donut',
    'pastry',
    'pie',
    'tart',
    'crepe',
    'pancake',
    'churros',
    'dessert',
    'manis',
    'coklat',
    'cokelat',
    'matcha',
    'greentea',
    'caramel',
    'vanilla',
    'stroberi',
    'strawberry',
  ];

  final TextEditingController _searchController = TextEditingController();
  late List<model.MenuItem> _menuItems;
  late Map<String, int> _quantities;
  final Map<String, String> _notes = {};
  String _selectedFilter = 'semua';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _menuItems = List<model.MenuItem>.from(widget.menuList);
    _quantities = {for (final item in _menuItems) item.id: 0};
  }

  @override
  void didUpdateWidget(covariant OrderPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.menuList != widget.menuList) {
      _syncMenuItems(widget.menuList);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _syncMenuItems(List<model.MenuItem> updatedList) {
    final Map<String, int> nextQuantities = {};
    final Map<String, String> nextNotes = {};

    for (final item in updatedList) {
      if (item.tersedia) {
        final int prevQty = _quantities[item.id] ?? 0;
        if (prevQty > 0) {
          nextQuantities[item.id] = prevQty;
          final String? prevNote = _notes[item.id];
          if (prevNote != null && prevNote.isNotEmpty) {
            nextNotes[item.id] = prevNote;
          }
        }
      }
    }

    setState(() {
      _menuItems = List<model.MenuItem>.from(updatedList);
      _quantities = nextQuantities;
      _notes
        ..clear()
        ..addAll(nextNotes);
    });
  }

  Future<void> _openMenuManagement() async {
    final List<model.MenuItem>? returned =
        await Navigator.push<List<model.MenuItem>>(
      context,
      MaterialPageRoute(
        builder: (_) => MenuListPage(initialMenuList: _menuItems),
      ),
    );

    final List<model.MenuItem> latestMenu =
        returned ?? await MenuStorageService.loadMenuItems();

    if (!mounted) return;
    _syncMenuItems(latestMenu);
    widget.onMenuUpdated?.call(latestMenu);
  }

  Future<void> _openHistoryScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const TransactionHistoryScreen(),
      ),
    );
  }

  int get _totalItems =>
      _quantities.values.fold(0, (sum, count) => sum + count);

  int get _totalPrice {
    int total = 0;
    for (final menu in _menuItems) {
      final int qty = _quantities[menu.id] ?? 0;
      total += menu.harga * qty;
    }
    return total;
  }

  bool _isSweetFood(model.MenuItem item) {
    final String lowerName = item.nama.toLowerCase();
    return _sweetKeywords.any((keyword) => lowerName.contains(keyword));
  }

  List<model.MenuItem> get _filteredList {
    final String q = _searchQuery.trim().toLowerCase();
    return _menuItems.where((m) {
      final bool matchesCategory;
      switch (_selectedFilter) {
        case 'minuman':
          matchesCategory = m.isMinuman;
          break;
        case 'gurih':
          matchesCategory = m.isMakanan && !_isSweetFood(m);
          break;
        case 'manis':
          matchesCategory = m.isMakanan && _isSweetFood(m);
          break;
        case 'semua':
        default:
          matchesCategory = true;
          break;
      }
      final bool matchesQuery = q.isEmpty || m.nama.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  String _effectiveNoteType(model.MenuItem item) {
    final String explicit = item.normalizedTipeCatatan;
    if (explicit != 'otomatis') {
      return explicit;
    }
    if (!item.isMakanan) {
      return 'minuman';
    }
    return _isSweetFood(item) ? 'manis' : 'gurih';
  }

  List<String> _presetNotesFor(model.MenuItem item) {
    switch (_effectiveNoteType(item)) {
      case 'minuman':
        return _drinkPresetNotes;
      case 'manis':
        return _sweetFoodPresetNotes;
      case 'gurih':
      default:
        return _savoryFoodPresetNotes;
    }
  }

  String _placeholderHintFor(model.MenuItem item) {
    switch (_effectiveNoteType(item)) {
      case 'minuman':
        return 'Contoh: Es sedikit, tanpa gula...';
      case 'manis':
        return 'Contoh: Kurang manis, tambah keju...';
      case 'gurih':
      default:
        return 'Contoh: Level pedas sedang, pisah sambal...';
    }
  }

  void _increment(model.MenuItem item) {
    if (!item.tersedia) {
      NeoTopToast.show(
        context,
        message: '${item.nama} sedang stok habis.',
        backgroundColor: AppColors.primaryCoral,
        icon: Icons.block,
      );
      return;
    }
    setState(() {
      _quantities[item.id] = (_quantities[item.id] ?? 0) + 1;
    });
  }

  void _decrement(String id) {
    final int current = _quantities[id] ?? 0;
    if (current > 0) {
      final int next = current - 1;
      setState(() {
        _quantities[id] = next;
        if (next == 0) {
          _notes.remove(id);
        }
      });
    }
  }

  void _resetOrder() {
    setState(() {
      _quantities.clear();
      _notes.clear();
    });
  }

  Future<void> _editItemNote(model.MenuItem item) async {
    if (!item.tersedia) return;
    if ((_quantities[item.id] ?? 0) <= 0) {
      _increment(item);
    }

    final String? result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return _NoteBottomSheet(
          itemName: item.nama,
          initialNote: _notes[item.id] ?? '',
          presetNotes: _presetNotesFor(item),
          placeholderHint: _placeholderHintFor(item),
        );
      },
    );

    if (result != null && mounted) {
      setState(() {
        if (result.isEmpty) {
          _notes.remove(item.id);
        } else {
          _notes[item.id] = result;
        }
      });
    }
  }

  Future<void> _proceedToCheckout() async {
    final List<OrderItem> selected = [];
    for (final menu in _menuItems) {
      final int qty = _quantities[menu.id] ?? 0;
      if (qty > 0 && menu.tersedia) {
        final String? note = _notes[menu.id];
        selected.add(
          OrderItem(
            menu: menu,
            jumlah: qty,
            catatan: (note != null && note.isNotEmpty) ? note : null,
          ),
        );
      }
    }

    if (selected.isEmpty) {
      NeoTopToast.show(
        context,
        message: 'Pilih minimal 1 item menu yang ready untuk dipesan.',
        backgroundColor: AppColors.primaryCoral,
        icon: Icons.warning_amber_rounded,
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
      NeoTopToast.show(
        context,
        message: 'Transaksi selesai dan disimpan ke riwayat.',
        backgroundColor: AppColors.secondaryYellow,
        icon: Icons.check_circle_outline,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canPop = Navigator.canPop(context);
    final filtered = _filteredList;
    final int minumanCount = _menuItems.where((m) => m.isMinuman).length;
    final int gurihCount =
        _menuItems.where((m) => m.isMakanan && !_isSweetFood(m)).length;
    final int manisCount =
        _menuItems.where((m) => m.isMakanan && _isSweetFood(m)).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir Warung Kopi'),
        leading: canPop
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.restaurant_menu),
            tooltip: 'Kelola Menu',
            onPressed: _openMenuManagement,
          ),
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'Riwayat & Profit',
            onPressed: _openHistoryScreen,
          ),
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
      body: _menuItems.isEmpty
          ? NeoEmptyState(
              title: 'Belum Ada Data Menu',
              message:
                  'Menu warung kopi belum tersedia. Buka Kelola Menu untuk menambahkan item.',
              actionLabel: 'Buka Kelola Menu',
              onAction: _openMenuManagement,
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        onChanged: (val) => setState(() => _searchQuery = val),
                        decoration: InputDecoration(
                          hintText: 'Cari nama menu...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppColors.borderDark,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    color: AppColors.borderDark,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.surfaceCard,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: AppColors.borderDark,
                              width: 2.0,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: AppColors.borderDark,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFilterChip(
                              'semua',
                              'Semua (${_menuItems.length})',
                            ),
                            const SizedBox(width: 8),
                            _buildFilterChip(
                                'minuman', 'Minuman ($minumanCount)'),
                            const SizedBox(width: 8),
                            _buildFilterChip('gurih', 'Gurih ($gurihCount)'),
                            const SizedBox(width: 8),
                            _buildFilterChip('manis', 'Manis ($manisCount)'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'Tidak ada menu yang cocok dengan filter atau pencarian.',
                            textAlign: TextAlign.center,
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
                            mainAxisExtent: 242,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final model.MenuItem item = filtered[index];
                            final bool isAvailable = item.tersedia;
                            final int qty =
                                isAvailable ? (_quantities[item.id] ?? 0) : 0;
                            final String? note = _notes[item.id];
                            final int itemSubtotal = item.harga * qty;
                            final bool isMakanan = item.isMakanan;
                            final Color categoryColor = isMakanan
                                ? AppColors.primaryCoral
                                : AppColors.secondaryYellow;

                            return Opacity(
                              opacity: isAvailable ? 1.0 : 0.65,
                              child: NeoCard(
                                padding: const EdgeInsets.all(10),
                                color: !isAvailable
                                    ? AppColors.surfaceCardAlt
                                    : (qty > 0
                                        ? AppColors.surfaceCardAlt
                                        : AppColors.surfaceCard),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: isAvailable
                                                ? categoryColor
                                                : const Color(0xFFE5E7EB),
                                            borderRadius:
                                                BorderRadius.circular(8),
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
                                            label: isAvailable
                                                ? (isMakanan
                                                    ? 'Makanan'
                                                    : 'Minuman')
                                                : 'Stok Habis',
                                            backgroundColor: isAvailable
                                                ? categoryColor
                                                : AppColors.primaryCoral,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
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
                                    const SizedBox(height: 3),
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
                                    if (isAvailable && qty > 0) ...[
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
                                      const SizedBox(height: 4),
                                      GestureDetector(
                                        onTap: () => _editItemNote(item),
                                        child: Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (note != null &&
                                                    note.isNotEmpty)
                                                ? AppColors.secondaryYellow
                                                : AppColors.surfaceCard,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                              color: AppColors.borderDark,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Text(
                                            (note != null && note.isNotEmpty)
                                                ? 'Catatan: $note'
                                                : '+ Catatan',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textMain,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                    const Spacer(),
                                    Row(
                                      children: [
                                        _buildStepperButton(
                                          icon: Icons.remove,
                                          color: (isAvailable && qty > 0)
                                              ? AppColors.surfaceCard
                                              : const Color(0xFFE5E7EB),
                                          onTap: (isAvailable && qty > 0)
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
                                              color: (isAvailable && qty > 0)
                                                  ? AppColors.secondaryYellow
                                                  : AppColors.surfaceCard,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: AppColors.borderDark,
                                                width: 2.0,
                                              ),
                                            ),
                                            child: Text(
                                              isAvailable ? '$qty' : 'Habis',
                                              style: TextStyle(
                                                fontSize: isAvailable ? 14 : 12,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.textMain,
                                              ),
                                            ),
                                          ),
                                        ),
                                        _buildStepperButton(
                                          icon: Icons.add,
                                          color: isAvailable
                                              ? AppColors.accentTeal
                                              : const Color(0xFFE5E7EB),
                                          onTap: isAvailable
                                              ? () => _increment(item)
                                              : null,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      bottomSheet: _menuItems.isEmpty
          ? null
          : Container(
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
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.textMain,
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

class _NoteBottomSheet extends StatefulWidget {
  final String itemName;
  final String initialNote;
  final List<String> presetNotes;
  final String placeholderHint;

  const _NoteBottomSheet({
    required this.itemName,
    required this.initialNote,
    required this.presetNotes,
    required this.placeholderHint,
  });

  @override
  State<_NoteBottomSheet> createState() => _NoteBottomSheetState();
}

class _NoteBottomSheetState extends State<_NoteBottomSheet> {
  late final TextEditingController _controller;
  late String _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialNote;
    _controller = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setNoteText(String value) {
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    setState(() {
      _draft = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          border: Border(
            top: BorderSide(color: AppColors.borderDark, width: 2.5),
            left: BorderSide(color: AppColors.borderDark, width: 2.5),
            right: BorderSide(color: AppColors.borderDark, width: 2.5),
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Catatan: ${widget.itemName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.presetNotes.map((preset) {
                    final bool active =
                        _draft.toLowerCase() == preset.toLowerCase();
                    return GestureDetector(
                      onTap: () => _setNoteText(active ? '' : preset),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.secondaryYellow
                              : AppColors.surfaceCardAlt,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.borderDark,
                            width: 2.0,
                          ),
                        ),
                        child: Text(
                          preset,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _controller,
                  autofocus: true,
                  maxLength: 40,
                  onChanged: (val) => setState(() => _draft = val),
                  decoration: InputDecoration(
                    hintText: widget.placeholderHint,
                    filled: true,
                    fillColor: AppColors.surfaceCardAlt,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: AppColors.borderDark,
                        width: 2.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: AppColors.borderDark,
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: NeoButton(
                        label: 'Hapus',
                        backgroundColor: AppColors.surfaceCard,
                        onPressed: () => Navigator.pop(context, ''),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: NeoButton(
                        label: 'Simpan',
                        backgroundColor: AppColors.secondaryYellow,
                        onPressed: () =>
                            Navigator.pop(context, _controller.text.trim()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}