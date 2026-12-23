import "package:expenzo/utils/logger.dart";
import '../models/adapters/budget_adapter.dart';
import '../models/budget_model.dart';
import 'hive_service.dart';

/// Budget Service
///
/// Handles budget business logic with Hive local storage
class BudgetService {
  static BudgetService? _instance;
  static BudgetService get instance => _instance ??= BudgetService._();

  BudgetService._();

  final HiveService _hiveService = HiveService.instance;

  /// Add a new budget
  Future<void> addBudget(Budget budget) async {
    try {
      final box = _hiveService.budgets;
      final hiveBudget = HiveBudget.fromBudget(budget);
      await box.put(budget.id, hiveBudget);
      AppLogger.d('Budget added: ${budget.id}');
    } catch (e) {
      AppLogger.d('Failed to add budget: $e');
      rethrow;
    }
  }

  /// Update an existing budget
  Future<void> updateBudget(Budget budget) async {
    try {
      final box = _hiveService.budgets;
      final hiveBudget = HiveBudget.fromBudget(budget);
      await box.put(budget.id, hiveBudget);
      AppLogger.d('Budget updated: ${budget.id}');
    } catch (e) {
      AppLogger.d('Failed to update budget: $e');
      rethrow;
    }
  }

  /// Delete a budget
  Future<void> deleteBudget(String budgetId) async {
    try {
      final box = _hiveService.budgets;
      await box.delete(budgetId);
      AppLogger.d('Budget deleted: $budgetId');
    } catch (e) {
      AppLogger.d('Failed to delete budget: $e');
      rethrow;
    }
  }

  /// Get a budget by ID
  Budget? getBudget(String budgetId) {
    try {
      final box = _hiveService.budgets;
      final hiveBudget = box.get(budgetId);
      if (hiveBudget == null) return null;
      return hiveBudget.toBudget();
    } catch (e) {
      AppLogger.d('Failed to get budget: $e');
      return null;
    }
  }

  /// Get all budgets
  List<Budget> getAllBudgets() {
    try {
      final box = _hiveService.budgets;
      return box.values
          .cast<HiveBudget>()
          .map((hiveBudget) => hiveBudget.toBudget())
          .toList();
    } catch (e) {
      AppLogger.d('Failed to get all budgets: $e');
      return [];
    }
  }

  /// Get budget by month (returns null if no budget exists for [month]).
  Budget? getBudgetByMonth(String month) {
    try {
      final budgets = getAllBudgets();
      for (final budget in budgets) {
        if (budget.month == month) return budget;
      }
      return null;
    } catch (e) {
      AppLogger.d('Failed to get budget by month: $e');
      return null;
    }
  }

  /// Update budget expenses
  Future<void> updateBudgetExpenses(
    String budgetId,
    double newTotalExpenses,
  ) async {
    try {
      final budget = getBudget(budgetId);
      if (budget != null) {
        final updatedBudget = budget.copyWith(totalExpenses: newTotalExpenses);
        await updateBudget(updatedBudget);
      }
    } catch (e) {
      AppLogger.d('Failed to update budget expenses: $e');
      rethrow;
    }
  }

  /// Get budget category by name (returns null if not found).
  BudgetCategory? getBudgetCategory(String budgetId, String categoryName) {
    try {
      final budget = getBudget(budgetId);
      if (budget == null) return null;
      for (final category in budget.categories) {
        if (category.name == categoryName) return category;
      }
      return null;
    } catch (e) {
      AppLogger.d('Failed to get budget category: $e');
      return null;
    }
  }

  /// Clear all budgets
  Future<void> clearAllBudgets() async {
    try {
      final box = _hiveService.budgets;
      await box.clear();
      AppLogger.d('All budgets cleared');
    } catch (e) {
      AppLogger.d('Failed to clear all budgets: $e');
      rethrow;
    }
  }
}
