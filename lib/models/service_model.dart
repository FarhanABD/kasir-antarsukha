class ServiceModel {
  final int id;
  final String name;
  final int price;

  ServiceModel({required this.id, required this.name, required this.price});

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'],
      name: json['name'],
      price: int.parse(json['price'].toString()),
    );
  }

  // ===============================
  // 🔑 PENTING UNTUK DROPDOWN
  // ===============================
  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ServiceModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
