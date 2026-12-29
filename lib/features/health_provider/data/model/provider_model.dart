class ProviderModel {
  final int id;
  final String name;
  final String? address;
  final String? phone;
  final String? email;
  final String? city;
  final String? state;

  /// For example "Hospital" or "Dental".
  final String? category;
  final int? tier;

  const ProviderModel({
    required this.id,
    required this.name,
    this.address,
    this.phone,
    this.email,
    this.city,
    this.state,
    this.category,
    this.tier,
  });

  factory ProviderModel.fromJson(Map<String, dynamic> json) {
    return ProviderModel(
      id: int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
      address: json['address']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      category: json['category']?.toString(),
      tier: int.tryParse(json['tier']?.toString() ?? ''),
    );
  }

  /// For example "Ikeja, Lagos".
  String get location =>
      [city, state].whereType<String>().where((e) => e.isNotEmpty).join(', ');
}
