import 'package:uas_pmobile/models/menu_item.dart';

class OrderItem {
  final MenuItem menu;
  int jumlah;
  String? catatan;

  OrderItem({
    required this.menu,
    this.jumlah = 1,
    this.catatan,
  });

  int get subtotal => menu.harga * jumlah;

  String? get catatanBersih {
    final String trimmed = (catatan ?? '').trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Map<String, dynamic> toJson() {
    return {
      'menu': menu.toJson(),
      'jumlah': jumlah,
      if (catatanBersih != null) 'catatan': catatanBersih,
    };
  }

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final dynamic rawCatatan = json['catatan'];
    final String? parsedCatatan =
        rawCatatan is String && rawCatatan.trim().isNotEmpty
            ? rawCatatan.trim()
            : null;

    return OrderItem(
      menu: MenuItem.fromJson(json['menu'] as Map<String, dynamic>),
      jumlah: (json['jumlah'] as num?)?.toInt() ?? 1,
      catatan: parsedCatatan,
    );
  }

  OrderItem copyWith({
    MenuItem? menu,
    int? jumlah,
    String? catatan,
    bool clearCatatan = false,
  }) {
    return OrderItem(
      menu: menu ?? this.menu,
      jumlah: jumlah ?? this.jumlah,
      catatan: clearCatatan ? null : (catatan ?? this.catatan),
    );
  }
}