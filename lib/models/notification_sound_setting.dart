class NotificationSoundSetting {
  const NotificationSoundSetting({
    required this.source,
    required this.preset,
    this.customUrl,
  });

  final String source;
  final String preset;
  final String? customUrl;

  bool get usesCustomSound => source == 'custom' && (customUrl ?? '').isNotEmpty;

  factory NotificationSoundSetting.fromJson(Map<String, dynamic> json) {
    return NotificationSoundSetting(
      source: json['source']?.toString() ?? 'default',
      preset: json['preset']?.toString() ?? 'bell',
      customUrl: json['custom_url']?.toString(),
    );
  }
}
