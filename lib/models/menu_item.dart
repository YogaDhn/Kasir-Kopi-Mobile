class MenuItem {
  final String id;
  final String nama;
  final int harga;
  final String kategori; // 'minuman' atau 'makanan'
  final String tipeCatatan; // 'otomatis', 'minuman', 'gurih', 'manis'
  final bool tersedia; // true = Ready, false = Stok Habis

  const MenuItem({
    required this.id,
    required this.nama,
    required this.harga,
    this.kategori = 'minuman',
    this.tipeCatatan = 'otomatis',
    this.tersedia = true,
  });

  bool get isMinuman => kategori.toLowerCase() == 'minuman';
  bool get isMakanan => kategori.toLowerCase() == 'makanan';
  bool get isHabis => !tersedia;

  String get normalizedTipeCatatan {
    switch (tipeCatatan.toLowerCase()) {
      case 'minuman':
        return 'minuman';
      case 'gurih':
        return 'gurih';
      case 'manis':
        return 'manis';
      default:
        return 'otomatis';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'harga': harga,
      'kategori': kategori,
      'tipeCatatan': normalizedTipeCatatan,
      'tersedia': tersedia,
    };
  }

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    final String rawNama = json['nama'] as String? ?? '';
    final String? rawKategori = json['kategori'] as String?;

    String resolvedKategori;
    if (rawKategori != null && rawKategori.trim().isNotEmpty) {
      resolvedKategori = rawKategori.trim().toLowerCase();
    } else {
      final String lowerName = rawNama.toLowerCase();
      if (lowerName.contains('roti') ||
          lowerName.contains('pisang') ||
          lowerName.contains('goreng') ||
          lowerName.contains('mie') ||
          lowerName.contains('snack') ||
          lowerName.contains('nasi') ||
          lowerName.contains('kentang') ||
          lowerName.contains('makan')) {
        resolvedKategori = 'makanan';
      } else {
        resolvedKategori = 'minuman';
      }
    }

    final dynamic rawTipe = json['tipeCatatan'];
    final String resolvedTipe = (rawTipe is String && rawTipe.trim().isNotEmpty)
        ? rawTipe.trim().toLowerCase()
        : 'otomatis';

    final bool resolvedTersedia = json['tersedia'] is bool
        ? json['tersedia'] as bool
        : true;

    return MenuItem(
      id: json['id'] as String? ?? '',
      nama: rawNama,
      harga: (json['harga'] as num?)?.toInt() ?? 0,
      kategori: resolvedKategori,
      tipeCatatan: resolvedTipe,
      tersedia: resolvedTersedia,
    );
  }

  MenuItem copyWith({
    String? id,
    String? nama,
    int? harga,
    String? kategori,
    String? tipeCatatan,
    bool? tersedia,
  }) {
    return MenuItem(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      harga: harga ?? this.harga,
      kategori: kategori ?? this.kategori,
      tipeCatatan: tipeCatatan ?? this.tipeCatatan,
      tersedia: tersedia ?? this.tersedia,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MenuItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          nama == other.nama &&
          harga == other.harga &&
          kategori == other.kategori &&
          normalizedTipeCatatan == other.normalizedTipeCatatan &&
          tersedia == other.tersedia;

  @override
  int get hashCode =>
      id.hashCode ^
      nama.hashCode ^
      harga.hashCode ^
      kategori.hashCode ^
      normalizedTipeCatatan.hashCode ^
      tersedia.hashCode;
}