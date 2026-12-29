import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/providers/database_providers.dart';
import '../../../../domain/entities/savings_goal_entity.dart';
import '../../../../domain/repositories/goal_repository.dart';

final goalsStreamProvider =
    StreamProvider.autoDispose<List<SavingsGoalEntity>>((ref) {
  return ref.watch(goalRepositoryProvider).watchGoals();
});

class GoalsSummary {
  const GoalsSummary({
    required this.goals,
    required this.totalSavedPaise,
    required this.totalTargetPaise,
  });

  final List<SavingsGoalEntity> goals;
  final int totalSavedPaise;
  final int totalTargetPaise;

  double get ratio => totalTargetPaise <= 0
      ? 0
      : (totalSavedPaise / totalTargetPaise).clamp(0, 1);
  int get percentSaved =>
      totalTargetPaise <= 0 ? 0 : ((totalSavedPaise * 100) ~/ totalTargetPaise);
}

final goalsSummaryProvider =
    Provider.autoDispose<AsyncValue<GoalsSummary>>((ref) {
  final goalsAsync = ref.watch(goalsStreamProvider);
  return goalsAsync.whenData((goals) {
    var totalSaved = 0;
    var totalTarget = 0;
    for (final goal in goals) {
      totalSaved += goal.savedPaise;
      totalTarget += goal.targetPaise;
    }
    return GoalsSummary(
      goals: goals,
      totalSavedPaise: totalSaved,
      totalTargetPaise: totalTarget,
    );
  });
});

class GoalController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<String> create(CreateGoalInput input) async {
    state = const AsyncLoading();
    try {
      final id = await ref.read(goalRepositoryProvider).createGoal(input);
      state = const AsyncData(null);
      return id;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> updateGoal(UpdateGoalInput input) async {
    state = const AsyncLoading();
    try {
      await ref.read(goalRepositoryProvider).updateGoal(input);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> contribute(String id, int amountPaise) async {
    state = const AsyncLoading();
    try {
      await ref.read(goalRepositoryProvider).addContribution(id, amountPaise);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> delete(String id) async {
    state = const AsyncLoading();
    try {
      await ref.read(goalRepositoryProvider).deleteGoal(id);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final goalControllerProvider = AsyncNotifierProvider<GoalController, void>(
  GoalController.new,
);
