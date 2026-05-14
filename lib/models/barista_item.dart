class BaristaItem {
  const BaristaItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.notes,
    required this.isReady,
    this.modifications = const [],
  });

  final int id;
  final String name;
  final int quantity;
  final String notes;
  final bool isReady;
  final List<String> modifications;

  factory BaristaItem.fromJson(Map<String, dynamic> json) {
    final modifications = json['modifications'];

    return BaristaItem(
      id: _int(json['id']),
      name: _string(json['name']),
      quantity: _int(json['quantity']),
      notes: _string(json['notes']),
      isReady: _bool(json['is_ready']),
      modifications: modifications is List
          ? modifications
                .map(_string)
                .where((value) => value.isNotEmpty)
                .toList()
          : const [],
    );
  }

  static int _int(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _string(dynamic value) {
    if (value == null) {
      return '';
    }

    final text = value.toString();
    return text == 'null' ? '' : text;
  }

  static bool _bool(dynamic value, {bool fallback = false}) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;

    final text = value.toString().trim().toLowerCase();
    if (text.isEmpty) return fallback;
    if (text == 'true' || text == '1' || text == 'yes') return true;
    if (text == 'false' || text == '0' || text == 'no') return false;

    return fallback;
  }
}
