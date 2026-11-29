import 'package:material_ui/material_ui.dart';
import 'package:uas_pmobile/models/menu_item.dart';
import 'package:uas_pmobile/pages/menu_form_page.dart';
import 'package:uas_pmobile/services/menu_storage_service.dart';
import 'package:uas_pmobile/theme/app_theme.dart';
import 'package:uas_pmobile/widgets/neo_badge.dart';
import 'package:uas_pmobile/widgets/neo_button.dart';
import 'package:uas_pmobile/widgets/neo_card.dart';
import 'package:uas_pmobile/widgets/neo_empty_state.dart';
import 'package:uas_pmobile/widgets/neo_top_toast.dart';

class MenuListPage extends StatefulWidget {
  final List<MenuItem> initialMenuList;

  const MenuListPage({super.key, this.initialMenuList = const []});

  @override
  State<MenuListPage> createState() => _MenuListPageState();
}

class _MenuListPageState extends State<MenuListPage> {
  final TextEditingController _searchController = TextEditingController();
  late List<MenuItem> _menuList;
  bool _hasChanges = false;
  String _selectedFilter = 'semua';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _menuList = List<MenuItem>.from(widget.initialMenuList);
    if (_menuList.isEmpty) {
      _loadInitialMenu();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialMenu() async {
    final List<MenuItem> loaded = await MenuStorageService.loadMenuItems();
    if (mounted && _menuList.isEmpty) {
      setState(() {
        _menuList = loaded;
      });
    }
  }

  Future<void> _persistMenu() async {
    await MenuStorageService.saveMenuItems(_menuList);
    _hasChanges = true;
  }

  List<MenuItem> get _filteredMenuList {
    final String q = _searchQuery.trim().toLowerCase();
    return _menuList.where((item) {
      final bool matchesFilter;
      switch (_selectedFilter) {
        case 'minuman':
          matchesFilter = item.isMinuman;
          break;
        case 'makanan':
          matchesFilter = item.isMakanan;
          break;
        case 'ready':
          matchesFilter = item.tersedia;
          break;
        case 'habis':
          matchesFilter = !item.tersedia;
          break;
        case 'semua':
        default:
          matchesFilter = true;
          break;
      }
      final bool matchesQuery = q.isEmpty || item.nama.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  Future<void> _setAvailability(MenuItem target, bool ready) async {
    if (target.tersedia == ready) return;
    final int index = _menuList.indexWhere((m) => m.id == target.id);
    if (index == -1) return;

    final MenuItem updated = target.copyWith(tersedia: ready);
    setState(() {
      _menuList[index] = updated;
    });
    await _persistMenu();
    if (!mounted) return;
    NeoTopToast.show(
      context,
      message: ready
          ? '${updated.nama} ditandai Ready.'
          : '${updated.nama} ditandai Stok Habis.',
      backgroundColor: ready ? AppColors.accentTeal : AppColors.primaryCoral,
      icon: ready ? Icons.check_circle_outline : Icons.block,
    );
  }

  Future<void> _toggleAvailability(MenuItem target) async {
    await _setAvailability(target, !target.tersedia);
  }

  Future<void> _addMenu() async {
    final MenuItem? created = await Navigator.push<MenuItem>(
      context,
      MaterialPageRoute(builder: (_) => const MenuFormPage()),
    );
    if (created != null && mounted) {
      setState(() {
        _menuList.add(created);
      });
      await _persistMenu();
      if (!mounted) return;
      NeoTopToast.show(
        context,
        message: 'Menu "${created.nama}" ditambahkan.',
        backgroundColor: AppColors.secondaryYellow,
        icon: Icons.check_circle_outline,
      );
    }
  }

  Future<void> _editMenu(MenuItem target) async {
    final int index = _menuList.indexWhere((m) => m.id == target.id);
    if (index == -1) return;

    final MenuItem? edited = await Navigator.push<MenuItem>(
      context,
      MaterialPageRoute(
        builder: (_) => MenuFormPage(initialItem: target),
      ),
    );
    if (edited != null && mounted) {
      setState(() {
        _menuList[index] = edited;
      });
      await _persistMenu();
      if (!mounted) return;
      NeoTopToast.show(
        context,
        message: 'Menu "${edited.nama}" diperbarui.',
        backgroundColor: AppColors.secondaryYellow,
        icon: Icons.check_circle_outline,
      );
    }
  }

  Future<void> _deleteMenu(MenuItem target) async {
    final int index = _menuList.indexWhere((m) => m.id == target.id);
    if (index == -1) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: NeoCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Hapus Menu?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Hapus "${target.nama}" dari daftar menu?',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: NeoButton(
                        label: 'Batal',
                        backgroundColor: AppColors.surfaceCard,
                        onPressed: () => Navigator.pop(dialogContext, false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: NeoButton(
                        label: 'Hapus',
                        backgroundColor: AppColors.primaryCoral,
                        onPressed: () => Navigator.pop(dialogContext, true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed == true && mounted) {
      setState(() {
        _menuList.removeAt(index);
      });
      await _persistMenu();
      if (!mounted) return;
      NeoTopToast.show(
        context,
        message: 'Menu "${target.nama}" dihapus.',
        backgroundColor: AppColors.primaryCoral,
        icon: Icons.delete_outline,
      );
    }
  }

  void _popWithResult() {
    Navigator.pop(context, _hasChanges ? _menuList : null);
  }

  @override
  Widget build(BuildContext context) {
    final List<MenuItem> filtered = _filteredMenuList;
    final int minumanCount = _menuList.where((m) => m.isMinuman).length;
    final int makananCount = _menuList.where((m) => m.isMakanan).length;
    final int readyCount = _menuList.where((m) => m.tersedia).length;
    final int habisCount = _menuList.where((m) => !m.tersedia).length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _popWithResult();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kelola Menu'),
          leading: Navigator.canPop(context)
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _popWithResult,
                )
              : null,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: NeoBadge(
                  label: '${filtered.length}/${_menuList.length} Menu',
                  backgroundColor: AppColors.secondaryYellow,
                ),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2.5),
            child: Container(color: AppColors.borderDark, height: 2.5),
          ),
        ),
        floatingActionButton: NeoButton(
          label: 'Tambah Menu',
          icon: Icons.add,
          backgroundColor: AppColors.accentTeal,
          onPressed: _addMenu,
        ),
        body: _menuList.isEmpty
            ? NeoEmptyState(
                title: 'Belum Ada Menu',
                message:
                    'Tambahkan menu kopi, minuman, atau makanan untuk mulai berjualan.',
                actionLabel: 'Tambah Menu Pertama',
                onAction: _addMenu,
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
                                value: 'semua',
                                label: 'Semua (${_menuList.length})',
                              ),
                              const SizedBox(width: 8),
                              _buildFilterChip(
                                value: 'minuman',
                                label: 'Minuman ($minumanCount)',
                              ),
                              const SizedBox(width: 8),
                              _buildFilterChip(
                                value: 'makanan',
                                label: 'Makanan ($makananCount)',
                              ),
                              const SizedBox(width: 8),
                              _buildFilterChip(
                                value: 'ready',
                                label: 'Ready ($readyCount)',
                              ),
                              const SizedBox(width: 8),
                              _buildFilterChip(
                                value: 'habis',
                                label: 'Habis ($habisCount)',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Tidak ada menu yang cocok dengan filter atau pencarian.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  NeoButton(
                                    label: 'Reset Filter',
                                    backgroundColor: AppColors.secondaryYellow,
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {
                                        _searchQuery = '';
                                        _selectedFilter = 'semua';
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final MenuItem item = filtered[index];
                              final bool isMakanan = item.isMakanan;
                              final Color categoryColor = isMakanan
                                  ? AppColors.primaryCoral
                                  : AppColors.secondaryYellow;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: NeoCard(
                                  padding: const EdgeInsets.all(14),
                                  color: item.tersedia
                                      ? AppColors.surfaceCard
                                      : AppColors.surfaceCardAlt,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 38,
                                            height: 38,
                                            decoration: BoxDecoration(
                                              color: categoryColor,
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
                                              size: 20,
                                              color: AppColors.textMain,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.nama,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.textMain,
                                                    decoration: item.tersedia
                                                        ? null
                                                        : TextDecoration
                                                            .lineThrough,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  AppFormatters.rupiah(
                                                      item.harga),
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.textMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          GestureDetector(
                                            onTap: () =>
                                                _toggleAvailability(item),
                                            child: NeoBadge(
                                              label: item.tersedia
                                                  ? 'Ready'
                                                  : 'Habis',
                                              backgroundColor: item.tersedia
                                                  ? AppColors.accentTeal
                                                  : AppColors.primaryCoral,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              _buildStatusChip(
                                                label: 'Ready',
                                                active: item.tersedia,
                                                activeColor:
                                                    AppColors.accentTeal,
                                                onTap: () => _setAvailability(
                                                    item, true),
                                              ),
                                              const SizedBox(width: 6),
                                              _buildStatusChip(
                                                label: 'Habis',
                                                active: !item.tersedia,
                                                activeColor:
                                                    AppColors.primaryCoral,
                                                onTap: () => _setAvailability(
                                                    item, false),
                                              ),
                                            ],
                                          ),
                                          Row(
                                            children: [
                                              GestureDetector(
                                                onTap: () => _editMenu(item),
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 10,
                                                    vertical: 6,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.bgCanvas,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    border: Border.all(
                                                      color:
                                                          AppColors.borderDark,
                                                      width: 1.5,
                                                    ),
                                                  ),
                                                  child: const Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.edit,
                                                          size: 15,
                                                          color: AppColors
                                                              .textMain),
                                                      SizedBox(width: 4),
                                                      Text(
                                                        'Edit',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: AppColors
                                                              .textMain,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              GestureDetector(
                                                onTap: () => _deleteMenu(item),
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 10,
                                                    vertical: 6,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.bgCanvas,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    border: Border.all(
                                                      color:
                                                          AppColors.borderDark,
                                                      width: 1.5,
                                                    ),
                                                  ),
                                                  child: const Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.delete_outline,
                                                          size: 15,
                                                          color: AppColors
                                                              .textMain),
                                                      SizedBox(width: 4),
                                                      Text(
                                                        'Hapus',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: AppColors
                                                              .textMain,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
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
      ),
    );
  }

  Widget _buildFilterChip({
    required String value,
    required String label,
  }) {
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

  Widget _buildStatusChip({
    required String label,
    required bool active,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? activeColor : AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.borderDark, width: 1.5),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.textMain,
          ),
        ),
      ),
    );
  }
}