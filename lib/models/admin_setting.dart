class AdminSetting {
  const AdminSetting({
    required this.id,
    required this.cafeName,
    this.logoUrl,
    this.contactPhone,
    this.contactEmail,
    this.address,
    this.businessHours,
    required this.deliveryFee,
    required this.notificationSoundSource,
    required this.notificationSoundPreset,
    this.notificationSoundUrl,
  });

  final int id;
  final String cafeName;
  final String? logoUrl;
  final String? contactPhone;
  final String? contactEmail;
  final String? address;
  final Map<String, dynamic>? businessHours;
  final double deliveryFee;
  final String notificationSoundSource;
  final String notificationSoundPreset;
  final String? notificationSoundUrl;

  factory AdminSetting.fromJson(Map<String, dynamic> json) {
    return AdminSetting(
      id: json['id'] as int? ?? 0,
      cafeName: json['cafe_name']?.toString() ?? '',
      logoUrl: json['logo_url']?.toString(),
      contactPhone: json['contact_phone']?.toString(),
      contactEmail: json['contact_email']?.toString(),
      address: json['address']?.toString(),
      businessHours: json['business_hours'] is Map<String, dynamic>
          ? json['business_hours'] as Map<String, dynamic>
          : null,
      deliveryFee:
          double.tryParse(json['delivery_fee']?.toString() ?? '0') ?? 0,
      notificationSoundSource:
          json['notification_sound_source']?.toString() ?? 'default',
      notificationSoundPreset:
          json['notification_sound_preset']?.toString() ?? 'bell',
      notificationSoundUrl: json['notification_sound_url']?.toString(),
    );
  }
}
