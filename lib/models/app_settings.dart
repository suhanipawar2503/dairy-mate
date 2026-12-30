class AppSettings {
  final String themeMode;
  final double defaultCowRate;
  final double defaultBuffaloRate;
  final String billingCycle; // '10days' or '15days'

  AppSettings({
    this.themeMode = 'system',
    this.defaultCowRate = 42.0,
    this.defaultBuffaloRate = 60.0,
    this.billingCycle = '10days',
  });

  AppSettings copyWith({
    String? themeMode,
    double? defaultCowRate,
    double? defaultBuffaloRate,
    String? billingCycle,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      defaultCowRate: defaultCowRate ?? this.defaultCowRate,
      defaultBuffaloRate: defaultBuffaloRate ?? this.defaultBuffaloRate,
      billingCycle: billingCycle ?? this.billingCycle,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'theme_mode': themeMode,
      'default_cow_rate': defaultCowRate,
      'default_buffalo_rate': defaultBuffaloRate,
      'billing_cycle': billingCycle,
    };
  }

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      themeMode: map['theme_mode'] ?? 'system',
      defaultCowRate: (map['default_cow_rate'] as num?)?.toDouble() ?? 42.0,
      defaultBuffaloRate: (map['default_buffalo_rate'] as num?)?.toDouble() ?? 60.0,
      billingCycle: map['billing_cycle'] ?? '10days',
    );
  }
}
