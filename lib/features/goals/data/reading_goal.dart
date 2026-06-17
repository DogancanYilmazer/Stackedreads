class ReadingGoal {
  const ReadingGoal({
    required this.year,
    required this.yearlyBookTarget,
    required this.monthlyBookTarget,
    required this.dailyPageTarget,
    required this.remindersEnabled,
    required this.reminderHour,
    required this.reminderMinute,
  });

  final int year;
  final int yearlyBookTarget;
  final int monthlyBookTarget;
  final int dailyPageTarget;
  final bool remindersEnabled;
  final int reminderHour;
  final int reminderMinute;

  factory ReadingGoal.defaults() {
    return ReadingGoal(
      year: DateTime.now().year,
      yearlyBookTarget: 24,
      monthlyBookTarget: 2,
      dailyPageTarget: 25,
      remindersEnabled: true,
      reminderHour: 20,
      reminderMinute: 30,
    );
  }

  factory ReadingGoal.fromMap(Map<String, dynamic> map) => ReadingGoal(
    year: _asInt(map['year'], DateTime.now().year),
    yearlyBookTarget: _asPositiveInt(map['yearlyBookTarget'], 24),
    monthlyBookTarget: _asPositiveInt(map['monthlyBookTarget'], 2),
    dailyPageTarget: _asPositiveInt(map['dailyPageTarget'], 25),
    remindersEnabled: map['remindersEnabled'] == true,
    reminderHour: _asInt(map['reminderHour'], 20),
    reminderMinute: _asInt(map['reminderMinute'], 30),
  );

  Map<String, dynamic> toMap() => {
    'year': year,
    'yearlyBookTarget': yearlyBookTarget,
    'monthlyBookTarget': monthlyBookTarget,
    'dailyPageTarget': dailyPageTarget,
    'remindersEnabled': remindersEnabled,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
  };

  ReadingGoal copyWith({
    int? yearlyBookTarget,
    int? monthlyBookTarget,
    int? dailyPageTarget,
    bool? remindersEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return ReadingGoal(
      year: year,
      yearlyBookTarget: yearlyBookTarget ?? this.yearlyBookTarget,
      monthlyBookTarget: monthlyBookTarget ?? this.monthlyBookTarget,
      dailyPageTarget: dailyPageTarget ?? this.dailyPageTarget,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }

  static int _asInt(Object? value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? fallback;
  }

  static int _asPositiveInt(Object? value, int fallback) {
    final parsed = _asInt(value, fallback);
    return parsed > 0 ? parsed : fallback;
  }
}
