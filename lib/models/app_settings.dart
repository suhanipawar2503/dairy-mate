class AppSettings {
  final String themeMode;

  AppSettings({
    this.themeMode = 'system',
  });

  AppSettings copyWith({
    String? themeMode,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': 1, // Always row 1
      'theme_mode': themeMode,
    };
  }

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      themeMode: map['theme_mode'] ?? 'system',
    );
  }
}
