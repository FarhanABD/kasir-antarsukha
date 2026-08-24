class AngkringanExpenseModel {
  final int id;
  final String namaPengeluaran;
  final int jumlah;
  final DateTime tanggal;
  final String? namaKasir;
  final String? buktiResi;
  final String status;

  AngkringanExpenseModel({
    required this.id,
    required this.namaPengeluaran,
    required this.jumlah,
    required this.tanggal,
    this.namaKasir,
    this.buktiResi,
    required this.status,
  });

  factory AngkringanExpenseModel.fromJson(Map<String, dynamic> json) {
    return AngkringanExpenseModel(
      id: json['id'],
      namaPengeluaran: json['nama_pengeluaran'] ?? '',
      jumlah: json['jumlah'] is int 
          ? json['jumlah'] 
          : (double.tryParse(json['jumlah']?.toString() ?? '0')?.toInt() ?? 0),
      tanggal: json['tanggal'] != null 
          ? DateTime.parse(json['tanggal']) 
          : DateTime.now(),
      namaKasir: json['nama_kasir'],
      buktiResi: json['bukti_resi'],
      status: json['status'] ?? 'pengajuan',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama_pengeluaran': namaPengeluaran,
      'jumlah': jumlah,
      'tanggal': tanggal.toIso8601String(),
      'nama_kasir': namaKasir,
      'bukti_resi': buktiResi,
      'status': status,
    };
  }
}
