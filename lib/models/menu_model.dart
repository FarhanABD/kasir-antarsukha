class MenuModel {
  final int id;
  final String nama;
  final int harga;
  final int? mitraId;

  MenuModel({
    required this.id,
    required this.nama,
    required this.harga,
    this.mitraId,
  });

  factory MenuModel.fromJson(Map<String, dynamic> json) {
    return MenuModel(
      id: json['id'],
      nama: json['nama'],
      harga: double.parse(json['harga']).toInt(), // 🔥 FIX
      mitraId: json['mitra_id'],
    );
  }
}
