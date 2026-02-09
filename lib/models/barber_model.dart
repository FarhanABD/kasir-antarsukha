class BarberModel {
  final int id;
  final String name;

  BarberModel({required this.id, required this.name});

  factory BarberModel.fromJson(Map<String, dynamic> json) {
    return BarberModel(id: json['id'], name: json['name']);
  }
}
