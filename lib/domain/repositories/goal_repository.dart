import '../entities/savings_goal_entity.dart';

class CreateGoalInput {
  const CreateGoalInput({
    required this.title,
    required this.targetPaise,
    this.savedPaise = 0,
    this.targetDate,
    this.iconKey = 'savings',
  });

  final String title;
  final int targetPaise;
  final int savedPaise;
  final DateTime? targetDate;
  final String iconKey;
}

class UpdateGoalInput {
  const UpdateGoalInput({
    required this.id,
    required this.title,
    required this.targetPaise,
    required this.savedPaise,
    this.targetDate,
    this.iconKey = 'savings',
  });

  final String id;
  final String title;
  final int targetPaise;
  final int savedPaise;
  final DateTime? targetDate;
  final String iconKey;
}

abstract interface class GoalRepository {
  Stream<List<SavingsGoalEntity>> watchGoals();
  Future<String> createGoal(CreateGoalInput input);
  Future<void> updateGoal(UpdateGoalInput input);
  Future<void> addContribution(String id, int amountPaise);
  Future<void> deleteGoal(String id);
}
