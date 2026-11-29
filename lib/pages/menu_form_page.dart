import 'package:material_ui/material_ui.dart';
import 'package:uas_pmobile/models/menu_item.dart';
import 'package:uas_pmobile/theme/app_theme.dart';
import 'package:uas_pmobile/widgets/neo_button.dart';
import 'package:uas_pmobile/widgets/neo_card.dart';

class MenuFormPage extends StatefulWidget {
  final MenuItem? initialItem;

  const MenuFormPage({super.key, this.initialItem});

  @override
  State<MenuFormPage> createState() => _MenuFormPageState();
}

class _MenuFormPageState extends State<MenuFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late String _selectedCategory;
  late String _selectedNoteType;
  late bool _isAvailable;

  static const List<({String value, String label})> _noteTypeOptions = [
    (value: 'otomatis', label: 'Otomatis'),
    (value: 'minuman', label: 'Minuman'),
    (value: 'gurih', label: 'Makanan Gurih'),
    (value: 'manis', label: 'Dessert / Manis'),
  ];

  bool get _isEditing => widget.initialItem != null;

  @override
  void initState() {
    super.initState();
    final MenuItem? item = widget.initialItem;
    _nameController = TextEditingController(text: item?.nama ?? '');
    _priceController = TextEditingController(
      text: item != null ? '${item.harga}' : '',
    );
    _selectedCategory = item?.isMakanan == true ? 'makanan' : 'minuman';
    _selectedNoteType = item?.normalizedTipeCatatan ?? 'otomatis';
    _isAvailable = item?.tersedia ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _handleSave() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final String name = _nameController.text.trim();
    final int price = int.parse(
      _priceController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );

    final MenuItem resultItem = MenuItem(
      id: widget.initialItem?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      nama: name,
      harga: price,
      kategori: _selectedCategory,
      tipeCatatan: _selectedNoteType,
      tersedia: _isAvailable,
    );

    Navigator.pop(context, resultItem);
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Menu' : 'Tambah Menu'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2.5),
          child: Container(color: AppColors.borderDark, height: 2.5),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 24),
          child: Form(
            key: _formKey,
            child: NeoCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Nama Menu',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Kopi Susu Gula Aren / Croissant',
                      filled: true,
                      fillColor: AppColors.bgCanvas,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.borderDark,
                          width: 2.0,
                        ),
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
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama menu wajib diisi.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Harga (Rp)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: 'Contoh: 18000',
                      filled: true,
                      fillColor: AppColors.bgCanvas,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.borderDark,
                          width: 2.0,
                        ),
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
                    validator: (value) {
                      final int parsed = int.tryParse(
                            (value ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
                          ) ??
                          0;
                      if (parsed <= 0) {
                        return 'Harga harus lebih dari Rp0.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Kategori Menu',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildChoiceChip(
                          label: 'Minuman',
                          selected: _selectedCategory == 'minuman',
                          activeColor: AppColors.secondaryYellow,
                          onTap: () =>
                              setState(() => _selectedCategory = 'minuman'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildChoiceChip(
                          label: 'Makanan',
                          selected: _selectedCategory == 'makanan',
                          activeColor: AppColors.primaryCoral,
                          onTap: () =>
                              setState(() => _selectedCategory = 'makanan'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Status Ketersediaan',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildChoiceChip(
                          label: 'Ready',
                          selected: _isAvailable,
                          activeColor: AppColors.accentTeal,
                          onTap: () => setState(() => _isAvailable = true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildChoiceChip(
                          label: 'Stok Habis',
                          selected: !_isAvailable,
                          activeColor: AppColors.primaryCoral,
                          onTap: () => setState(() => _isAvailable = false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Tipe Catatan Cepat',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Menentukan pilihan catatan cepat saat item dipesan.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _noteTypeOptions.map((opt) {
                      return _buildChoiceChip(
                        label: opt.label,
                        selected: _selectedNoteType == opt.value,
                        activeColor: AppColors.accentTeal,
                        onTap: () =>
                            setState(() => _selectedNoteType = opt.value),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  NeoButton(
                    label: _isEditing ? 'Simpan Perubahan' : 'Simpan Menu',
                    icon: Icons.check,
                    backgroundColor: AppColors.secondaryYellow,
                    isFullWidth: true,
                    minHeight: 50,
                    onPressed: _handleSave,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChoiceChip({
    required String label,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? activeColor : AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.borderDark, width: 2.0),
          boxShadow: [
            if (selected)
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
            fontSize: 13,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.textMain,
          ),
        ),
      ),
    );
  }
}