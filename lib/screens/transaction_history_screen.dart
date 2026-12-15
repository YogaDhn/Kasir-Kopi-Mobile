import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas_pmobile/models/transaction_record.dart';
import 'package:uas_pmobile/services/transaction_storage_service.dart';
import 'package:uas_pmobile/theme/app_theme.dart';
import 'package:uas_pmobile/widgets/neo_badge.dart';
import 'package:uas_pmobile/widgets/neo_button.dart';
import 'package:uas_pmobile/widgets/neo_card.dart';
import 'package:uas_pmobile/widgets/neo_empty_state.dart';
import 'package:uas_pmobile/widgets/neo_top_toast.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  List<TransactionRecord> _transactions = [];
  bool _isLoading = true;

  /// Menyimpan key tanggal terpilih (default `Hari Ini`, bisa `Kemarin` atau tanggal dari kalender).
  late String _selectedDateKey;

  @override
  void initState() {
    super.initState();
    _selectedDateKey = _todayKey;
    _loadHistory();
  }

  String get _todayKey => _formatDateOnly(DateTime.now());

  String get _yesterdayKey =>
      _formatDateOnly(DateTime.now().subtract(const Duration(days: 1)));

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final List<TransactionRecord> data =
        await TransactionStorageService.loadTransactions();

    setState(() {
      _transactions = data;
      _isLoading = false;
    });
  }

  String _formatDateOnly(DateTime dt) {
    const List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final String day = dt.day.toString().padLeft(2, '0');
    final String month = months[dt.month - 1];
    return '$day $month ${dt.year}';
  }

  Map<String, List<TransactionRecord>> get _groupedTransactions {
    final Map<String, List<TransactionRecord>> map = {};
    for (final t in _transactions) {
      map.putIfAbsent(t.formattedDate, () => []).add(t);
    }
    return map;
  }

  List<TransactionRecord> get _visibleTransactions {
    return _transactions
        .where((t) => t.formattedDate == _selectedDateKey)
        .toList();
  }

  List<({String nama, int qty})> _topSellingItems(
    List<TransactionRecord> records,
  ) {
    final Map<String, int> counts = {};
    for (final record in records) {
      for (final item in record.items) {
        final String name = item.menu.nama.trim();
        if (name.isEmpty) continue;
        counts[name] = (counts[name] ?? 0) + item.jumlah;
      }
    }

    final List<({String nama, int qty})> sorted = counts.entries
        .map((e) => (nama: e.key, qty: e.value))
        .toList()
      ..sort((a, b) => b.qty.compareTo(a.qty));

    return sorted.take(3).toList();
  }

  Future<void> _pickDateFromCalendar() async {
    final DateTime initialDate = _transactions
            .where((t) => t.formattedDate == _selectedDateKey)
            .map((t) => t.tanggalWaktu)
            .firstOrNull ??
        DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2030, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.secondaryYellow,
              onPrimary: AppColors.textMain,
              surface: AppColors.surfaceCard,
              onSurface: AppColors.textMain,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDateKey = _formatDateOnly(picked);
      });
    }
  }

  String _formatRecordItemsWithNotes(TransactionRecord record) {
    return record.items.map((item) {
      final String? note = item.catatanBersih;
      if (note != null) {
        return '${item.jumlah}x ${item.menu.nama} ($note)';
      }
      return '${item.jumlah}x ${item.menu.nama}';
    }).join(', ');
  }

  String _buildReceiptText(TransactionRecord record) {
    final StringBuffer buffer = StringBuffer()
      ..writeln('=== STRUK KASIR WARUNG KOPI ===')
      ..writeln('Tanggal: ${record.formattedDate} • ${record.formattedTime}')
      ..writeln('--------------------------------');

    for (final item in record.items) {
      buffer.writeln(
        '${item.jumlah}x ${item.menu.nama} = ${AppFormatters.rupiah(item.subtotal)}',
      );
      final String? note = item.catatanBersih;
      if (note != null) {
        buffer.writeln('   Catatan: $note');
      }
    }

    buffer
      ..writeln('--------------------------------')
      ..writeln('Total Bayar : ${AppFormatters.rupiah(record.totalBayar)}')
      ..writeln('Uang Tunai  : ${AppFormatters.rupiah(record.uangTunai)}')
      ..writeln('Kembalian   : ${AppFormatters.rupiah(record.kembalian)}')
      ..writeln('================================');

    return buffer.toString().trimRight();
  }

  Future<void> _confirmClearHistory() async {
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
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: AppDecorations.neoBox(
                        color: AppColors.primaryCoral,
                        radius: 8,
                        shadowOffset: const Offset(2, 2),
                      ),
                      child: const Icon(Icons.delete_sweep,
                          size: 24, color: AppColors.textMain),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Hapus Riwayat?',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMain,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Semua riwayat transaksi akan dihapus dari penyimpanan. Tindakan ini tidak dapat dibatalkan.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMain,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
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
                        label: 'Hapus Semua',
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

    if (confirmed == true) {
      await TransactionStorageService.clearTransactions();
      await _loadHistory();
      if (mounted) {
        NeoTopToast.show(
          context,
          message: 'Riwayat transaksi telah dibersihkan.',
          backgroundColor: AppColors.secondaryYellow,
          icon: Icons.check_circle_outline,
        );
      }
    }
  }

  void _showDetailReceipt(TransactionRecord record) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: NeoCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Struk Pembayaran',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(dialogContext),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${record.formattedDate} • ${record.formattedTime}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(color: AppColors.borderDark, thickness: 1.5),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: SingleChildScrollView(
                    child: Column(
                      children: record.items.map((item) {
                        final String? note = item.catatanBersih;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.jumlah}x ${item.menu.nama}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textMain,
                                      ),
                                    ),
                                    if (note != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        'Catatan: $note',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppFormatters.rupiah(item.subtotal),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Divider(color: AppColors.borderDark, thickness: 1.5),
                const SizedBox(height: 8),
                _buildReceiptRow(
                  'Total Bayar',
                  AppFormatters.rupiah(record.totalBayar),
                  isBold: true,
                ),
                const SizedBox(height: 4),
                _buildReceiptRow(
                  'Uang Tunai',
                  AppFormatters.rupiah(record.uangTunai),
                ),
                const SizedBox(height: 4),
                _buildReceiptRow(
                  'Kembalian',
                  AppFormatters.rupiah(record.kembalian),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: NeoButton(
                        label: 'Salin Struk',
                        icon: Icons.copy_rounded,
                        backgroundColor: AppColors.accentTeal,
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: _buildReceiptText(record)),
                          );
                          if (!dialogContext.mounted) return;
                          Navigator.pop(dialogContext);
                          if (!mounted) return;
                          NeoTopToast.show(
                            context,
                            message: 'Struk disalin ke clipboard.',
                            backgroundColor: AppColors.accentTeal,
                            icon: Icons.content_copy_rounded,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NeoButton(
                        label: 'Tutup',
                        backgroundColor: AppColors.secondaryYellow,
                        onPressed: () => Navigator.pop(dialogContext),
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
  }

  Widget _buildReceiptRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.textMain,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: AppColors.textMain,
          ),
        ),
      ],
    );
  }

  Widget _buildDateFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.secondaryYellow : AppColors.bgCanvas,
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
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: AppColors.textMain),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: AppColors.textMain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int todayProfit =
        TransactionStorageService.calculateTodayProfit(_transactions);
    final int todayCount =
        TransactionStorageService.calculateTodayCount(_transactions);
    final grouped = _groupedTransactions;
    final String todayKey = _todayKey;
    final String yesterdayKey = _yesterdayKey;
    final List<TransactionRecord> visibleTransactions = _visibleTransactions;

    final List<TransactionRecord> selectedDateRecords =
        grouped[_selectedDateKey] ?? const <TransactionRecord>[];
    final int selectedDateOmzet =
        selectedDateRecords.fold(0, (sum, t) => sum + t.totalBayar);
    final List<({String nama, int qty})> topItems =
        _topSellingItems(selectedDateRecords);

    final String activeDateLabel = _selectedDateKey == todayKey
        ? 'Hari Ini • $todayKey'
        : _selectedDateKey == yesterdayKey
            ? 'Kemarin • $yesterdayKey'
            : _selectedDateKey;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat & Profit'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_transactions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: const Icon(Icons.delete_sweep_outlined),
                tooltip: 'Hapus Semua Riwayat',
                onPressed: _confirmClearHistory,
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2.5),
          child: Container(color: AppColors.borderDark, height: 2.5),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.borderDark,
                strokeWidth: 3,
              ),
            )
          : _transactions.isEmpty
              ? const NeoEmptyState(
                  title: 'Belum Ada Riwayat Transaksi',
                  message:
                      'Belum ada transaksi kasir yang selesai. Lakukan pesanan dan pembayaran untuk mencatat profit.',
                  icon: Icons.receipt_long_outlined,
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Dashboard Profit Harian
                      NeoCard(
                        color: AppColors.secondaryYellow,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Profit Hari Ini',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textMain,
                                  ),
                                ),
                                NeoBadge(
                                  label: '$todayCount Transaksi',
                                  backgroundColor: AppColors.surfaceCard,
                                  icon: Icons.bolt,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                AppFormatters.rupiah(todayProfit),
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -1,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Omzet akumulatif transaksi yang sukses hari ini.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 2. Pemilih Tanggal & Rekap Tanggal Terpilih
                      NeoCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Pilih Tanggal Rekap',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textMain,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _pickDateFromCalendar,
                                  child: const NeoBadge(
                                    label: 'Kalender',
                                    backgroundColor: AppColors.accentTeal,
                                    icon: Icons.calendar_month,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildDateFilterChip(
                                    label: 'Hari Ini',
                                    isSelected: _selectedDateKey == todayKey,
                                    onTap: () => setState(
                                        () => _selectedDateKey = todayKey),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildDateFilterChip(
                                    label: 'Kemarin',
                                    isSelected:
                                        _selectedDateKey == yesterdayKey,
                                    onTap: () => setState(() =>
                                        _selectedDateKey = yesterdayKey),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.bgCanvas,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: AppColors.borderDark, width: 1.5),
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
                                        activeDateLabel,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textMain,
                                        ),
                                      ),
                                      Text(
                                        '${selectedDateRecords.length} transaksi selesai',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    AppFormatters.rupiah(selectedDateOmzet),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textMain,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3. Menu Terlaris Sesuai Tanggal Terpilih
                      NeoCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Menu Terlaris',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textMain,
                                  ),
                                ),
                                const NeoBadge(
                                  label: 'Top 3',
                                  backgroundColor: AppColors.secondaryYellow,
                                  icon: Icons.local_fire_department,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (topItems.isEmpty)
                              const Text(
                                'Belum ada penjualan pada tanggal ini.',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              )
                            else
                              ...topItems.asMap().entries.map((entry) {
                                final int rank = entry.key + 1;
                                final item = entry.value;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.bgCanvas,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: AppColors.borderDark,
                                        width: 1.5),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '#$rank ${item.nama}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textMain,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${item.qty} terjual',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.textMain,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 4. Daftar Transaksi Sesuai Tanggal Terpilih
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Transaksi • $activeDateLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMain,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          NeoBadge(
                            label: '${visibleTransactions.length} Data',
                            backgroundColor: AppColors.accentTeal,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (visibleTransactions.isEmpty)
                        NeoCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Text(
                                'Belum ada transaksi pada tanggal $_selectedDateKey.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              if (_selectedDateKey != todayKey) ...[
                                const SizedBox(height: 10),
                                NeoButton(
                                  label: 'Lihat Hari Ini',
                                  backgroundColor: AppColors.secondaryYellow,
                                  onPressed: () => setState(
                                      () => _selectedDateKey = todayKey),
                                ),
                              ],
                            ],
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: visibleTransactions.length,
                          itemBuilder: (context, index) {
                            final TransactionRecord record =
                                visibleTransactions[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GestureDetector(
                                onTap: () => _showDetailReceipt(record),
                                child: NeoCard(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: AppColors.bgCanvas,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  border: Border.all(
                                                      color:
                                                          AppColors.borderDark,
                                                      width: 1.5),
                                                ),
                                                child: Text(
                                                  record.formattedTime,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.textMain,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                record.formattedDate,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            AppFormatters.rupiah(
                                                record.totalBayar),
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                              color: AppColors.textMain,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        _formatRecordItemsWithNotes(record),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textMain,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Tunai: ${AppFormatters.rupiah(record.uangTunai)} • Kembali: ${AppFormatters.rupiah(record.kembalian)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right,
                                            size: 18,
                                            color: AppColors.textMain,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
    );
  }
}