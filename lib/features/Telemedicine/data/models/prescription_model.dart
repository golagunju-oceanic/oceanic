class PrescriptionItemModel {
  final String drugName;
  final String dosage;
  final String frequency; // e.g. "Twice Daily", "Every 8 hours"
  final int durationDays;

  PrescriptionItemModel({
    required this.drugName,
    required this.dosage,
    required this.frequency,
    required this.durationDays,
  });

  factory PrescriptionItemModel.fromJson(Map<String, dynamic> json) {
    return PrescriptionItemModel(
      drugName: json['drugName']?.toString() ?? '',
      dosage: json['dosage']?.toString() ?? '',
      frequency: json['frequency']?.toString() ?? 'Daily',
      durationDays: json['durationDays'] is int
          ? json['durationDays'] as int
          : int.tryParse(json['durationDays']?.toString() ?? '5') ?? 5,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'drugName': drugName,
      'dosage': dosage,
      'frequency': frequency,
      'durationDays': durationDays,
    };
  }
}

class PrescriptionModel {
  final String diagnosis;
  final String? clinicalNotes;
  final String? prescribedAt;
  final List<PrescriptionItemModel> items;

  PrescriptionModel({
    required this.diagnosis,
    this.clinicalNotes,
    this.prescribedAt,
    required this.items,
  });

  factory PrescriptionModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] ?? json['prescriptions'];
    final itemsList = <PrescriptionItemModel>[];

    if (rawItems is List) {
      for (var item in rawItems) {
        if (item is Map<String, dynamic>) {
          itemsList.add(PrescriptionItemModel.fromJson(item));
        }
      }
    }

    return PrescriptionModel(
      diagnosis: json['diagnosis']?.toString() ?? '',
      clinicalNotes:
          json['notes']?.toString() ?? json['clinicalNotes']?.toString(),
      prescribedAt: json['prescribedAt']?.toString(),
      items: itemsList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'diagnosis': diagnosis,
      'notes': clinicalNotes,
      'prescribedAt': prescribedAt,
      'items': items.map((e) => e.toJson()).toList(),
    };
  }
}
