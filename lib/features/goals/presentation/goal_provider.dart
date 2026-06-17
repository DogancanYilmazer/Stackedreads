import 'package:flutter/foundation.dart';

import '../../auth/presentation/auth_provider.dart' as app_auth;
import '../data/goal_repository.dart';
import '../data/reading_goal.dart';

class GoalProvider extends ChangeNotifier {
  GoalProvider(this._repository, this._authProvider) {
    _authProvider.addListener(_handleAuthChanged);
  }

  final GoalRepository _repository;
  final app_auth.AuthProvider _authProvider;
  ReadingGoal _goal = ReadingGoal.defaults();
  bool _disposed = false;

  ReadingGoal get goal => _goal;

  Future<void> load() async {
    final goal = _repository.getCurrentGoal();
    if (_disposed) return;
    _goal = goal;
    notifyListeners();
  }

  Future<void> update({
    int? yearlyBookTarget,
    int? monthlyBookTarget,
    int? dailyPageTarget,
    bool? remindersEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) async {
    _goal = _goal.copyWith(
      yearlyBookTarget: yearlyBookTarget,
      monthlyBookTarget: monthlyBookTarget,
      dailyPageTarget: dailyPageTarget,
      remindersEnabled: remindersEnabled,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
    );
    await _repository.save(_goal);
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _authProvider.removeListener(_handleAuthChanged);
    super.dispose();
  }

  void _handleAuthChanged() {
    Future.microtask(load);
  }
}
