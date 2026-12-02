import '../entities/reading_assignment.dart';
import '../entities/reading_plan.dart';

/// Read-only repository for the static bundled Bible reading schedule.
abstract interface class ReadingPlanRepository {
  Future<ReadingPlan> loadPlan();

  Future<ReadingAssignment?> getAssignmentById(String assignmentId);

  Future<ReadingAssignment?> getAssignmentByDay(int day);
}
