class AppSettings {
  final double cowRate;
  final double buffaloRate;
  final int cowGestationDays;
  final int buffaloGestationDays;
  final String themeMode;

  AppSettings({
    this.cowRate = 42.0,
    this.buffaloRate = 60.0,
    this.cowGestationDays = 283,
    this.buffaloGestationDays = 310,
    this.themeMode = 'system',
  });

  AppSettings copyWith({
    double? cowRate,
    double? buffaloRate,
    int? cowGestationDays,
    int? buffaloGestationDays,
    String? themeMode,
  }) {
    return AppSettings(
      cowRate: cowRate ?? this.cowRate,
      buffaloRate: buffaloRate ?? this.buffaloRate,
      cowGestationDays: cowGestationDays ?? this.cowGestationDays,
      buffaloGestationDays: buffaloGestationDays ?? this.buffaloGestationDays,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': 1, // Always row 1
      'cow_rate': cowRate,
      'buffalo_rate': buffaloRate,
      'cow_gestation_days': cowGestationDays,
      'buffalo_gestation_days': buffaloGestationDays,
      'theme_mode': themeMode,
    };
  }

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      cowRate: (map['cow_rate'] as num).toDouble(),
      buffaloRate: (map['buffalo_rate'] as num).toDouble(),
      cowGestationDays: map['cow_gestation_days'] as int,
      buffaloGestationDays: map['buffalo_gestation_days'] as int,
      themeMode: map['theme_mode'] ?? 'system',
    );
  }
}
