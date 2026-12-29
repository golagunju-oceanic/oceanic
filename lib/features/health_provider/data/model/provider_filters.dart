/// What the enrollee picked in the filter sheet. Null means "all".
class ProviderFilters {
  final int? tier;
  final String? type;
  final String? state;

  const ProviderFilters({this.tier, this.type, this.state});

  bool get isEmpty => tier == null && type == null && state == null;
}
