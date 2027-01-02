import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/monthly_target/mr_monthly_target.dart';
import '../../models/onboarding/mr.dart';
import '../../providers/monthly_target/mr_monthly_target_provider.dart';
import '../../providers/onboarding/mr_onboarding_provider.dart';
import '../../services/monthly_target/mr_monthly_target_services.dart';

class MRMonthlyTargetState {
  const MRMonthlyTargetState({
    this.selectedMRId = '',
    this.selectedMonth = 1,
    this.selectedYear = 2026,
    this.appliedTarget,
    this.allTargets = const [],
    this.hasSearched = false,
    this.isApplying = false,
    this.isLoadingAll = false,
    this.isSaving = false,
    this.error,
  });

  final String selectedMRId;
  final int selectedMonth;
  final int selectedYear;
  final MRMonthlyTarget? appliedTarget;
  final List<MRMonthlyTarget> allTargets;
  final bool hasSearched;
  final bool isApplying;
  final bool isLoadingAll;
  final bool isSaving;
  final String? error;

  MRMonthlyTargetState copyWith({
    String? selectedMRId,
    int? selectedMonth,
    int? selectedYear,
    MRMonthlyTarget? appliedTarget,
    bool clearAppliedTarget = false,
    List<MRMonthlyTarget>? allTargets,
    bool? hasSearched,
    bool? isApplying,
    bool? isLoadingAll,
    bool? isSaving,
    String? error,
    bool clearError = false,
  }) {
    return MRMonthlyTargetState(
      selectedMRId: selectedMRId ?? this.selectedMRId,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      selectedYear: selectedYear ?? this.selectedYear,
      appliedTarget: clearAppliedTarget
          ? null
          : appliedTarget ?? this.appliedTarget,
      allTargets: allTargets ?? this.allTargets,
      hasSearched: hasSearched ?? this.hasSearched,
      isApplying: isApplying ?? this.isApplying,
      isLoadingAll: isLoadingAll ?? this.isLoadingAll,
      isSaving: isSaving ?? this.isSaving,
      error: clearError ? null : error ?? this.error,
    );
  }

  bool get canApply => selectedMRId.isNotEmpty;
}

class MRMonthlyTargetNotifier extends Notifier<MRMonthlyTargetState> {
  late final MRMonthlyTargetServices _services;

  @override
  MRMonthlyTargetState build() {
    _services = ref.read(mrMonthlyTargetServicesProvider);
    final now = DateTime.now();
    final defaultYear = now.year < 2026 ? 2026 : now.year;
    return MRMonthlyTargetState(
      selectedMonth: now.month,
      selectedYear: defaultYear,
    );
  }

  void setSelectedMR(String mrId) {
    state = state.copyWith(
      selectedMRId: mrId,
      clearAppliedTarget: true,
      hasSearched: false,
      clearError: true,
    );
    if (mrId.isNotEmpty) {
      applyFilter();
    }
  }

  void setSelectedMonth(int month) {
    state = state.copyWith(
      selectedMonth: month,
      clearAppliedTarget: true,
      hasSearched: false,
      clearError: true,
    );
    if (state.canApply) {
      applyFilter();
    }
  }

  void setSelectedYear(int year) {
    state = state.copyWith(
      selectedYear: year,
      clearAppliedTarget: true,
      hasSearched: false,
      clearError: true,
    );
    if (state.canApply) {
      applyFilter();
    }
  }

  Future<void> loadAllTargets() async {
    state = state.copyWith(isLoadingAll: true);
    try {
      final list = await _services.getAll();
      final enriched = list
          .map((t) => t.copyWith(mrName: _resolveMRName(t.mrId)))
          .toList(growable: false);
      state = state.copyWith(allTargets: enriched, isLoadingAll: false);
    } catch (_) {
      state = state.copyWith(isLoadingAll: false);
    }
  }

  String _resolveMRName(String mrId) {
    final mrList = ref.read(mrListProvider);
    for (final mr in mrList) {
      if (mr.mrId == mrId) {
        return mr.name;
      }
    }
    return mrId;
  }

  MR? findSelectedMR() {
    final mrList = ref.read(mrListProvider);
    for (final mr in mrList) {
      if (mr.mrId == state.selectedMRId) {
        return mr;
      }
    }
    return null;
  }

  Future<void> applyFilter() async {
    if (!state.canApply) {
      state = state.copyWith(
        clearAppliedTarget: true,
        hasSearched: false,
        clearError: true,
      );
      return;
    }

    state = state.copyWith(isApplying: true, clearError: true);

    try {
      final target = await _services.getByMrYearMonth(
        state.selectedMRId,
        state.selectedYear,
        state.selectedMonth,
      );

      if (target == null) {
        state = state.copyWith(
          clearAppliedTarget: true,
          hasSearched: true,
          isApplying: false,
        );
        return;
      }

      state = state.copyWith(
        appliedTarget: target.copyWith(
          mrName: _resolveMRName(target.mrId),
        ),
        hasSearched: true,
        isApplying: false,
      );
    } on MRMonthlyTargetException catch (e) {
      state = state.copyWith(
        clearAppliedTarget: true,
        hasSearched: true,
        isApplying: false,
        error: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        clearAppliedTarget: true,
        hasSearched: true,
        isApplying: false,
        error: 'Failed to load monthly target.',
      );
    }
  }

  Future<void> setOrUpdateTarget({
    required String mrId,
    required int month,
    required int year,
    double? openingTargetRupees,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final saved = await _services.postOrUpdate(
        mrId: mrId,
        month: month,
        year: year,
        openingTargetRupees: openingTargetRupees,
      );

      state = state.copyWith(
        appliedTarget: saved.copyWith(mrName: _resolveMRName(saved.mrId)),
        hasSearched: true,
        isSaving: false,
        clearError: true,
      );
      await loadAllTargets();
    } on MRMonthlyTargetException catch (e) {
      state = state.copyWith(isSaving: false, error: e.message);
      rethrow;
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        error: 'Failed to save monthly target.',
      );
      rethrow;
    }
  }
}
