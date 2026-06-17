import '../../../core/storage/local_store.dart';
import 'reading_goal.dart';

class GoalRepository {
  GoalRepository(this._store);

  final LocalStore _store;

  ReadingGoal getCurrentGoal() {
    final year = DateTime.now().year;
    return _store.getGoal(year) ?? ReadingGoal.defaults();
  }

  Future<void> save(ReadingGoal goal) => _store.putGoal(goal);
}
