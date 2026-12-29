import 'provider_model.dart';

/// One page of the providers that the enrollee's plan covers.
class ProviderResponse {
  final List<ProviderModel> providers;
  final int page;
  final int total;
  final String? planName;
  final List<int> planTiers;

  /// The filters that will find something for this enrollee.
  final List<int> tierOptions;
  final List<String> typeOptions;
  final List<String> stateOptions;
  final String? message;

  const ProviderResponse({
    required this.providers,
    required this.page,
    required this.total,
    this.planName,
    this.planTiers = const [],
    this.tierOptions = const [],
    this.typeOptions = const [],
    this.stateOptions = const [],
    this.message,
  });

  factory ProviderResponse.fromJson(Map<String, dynamic> json) {
    final pagination = _map(json['pagination']);
    final plan = _map(json['plan']);
    final filters = _map(json['filters']);

    return ProviderResponse(
      providers: _list(json['data'])
          .whereType<Map>()
          .map((e) => ProviderModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      page: _int(pagination['page']) ?? 1,
      total: _int(pagination['total']) ?? 0,
      planName: plan['name']?.toString(),
      planTiers: _ints(plan['tiers']),
      tierOptions: _ints(filters['tiers']),
      typeOptions: _strings(filters['types']),
      stateOptions: _strings(filters['states']),
      message: json['message']?.toString(),
    );
  }

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};
  static List<dynamic> _list(dynamic value) => value is List ? value : const [];
  static int? _int(dynamic value) => int.tryParse(value?.toString() ?? '');
  static List<int> _ints(dynamic value) =>
      _list(value).map(_int).whereType<int>().toList();
  static List<String> _strings(dynamic value) =>
      _list(value).map((e) => e.toString()).toList();
}
