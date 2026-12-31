import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/chemist_shop/asm_chemist_shop.dart';
import '../models/chemist_shop/mr_chemist_shop.dart';
import '../models/dashboard.dart';
import '../models/distributor.dart';
import '../models/doctor_network/asm_doctor_network.dart';
import '../models/doctor_network/mr_doctor_network.dart';
import '../models/onboarding/asm.dart';
import '../models/onboarding/mr.dart';
import '../models/order/asm_order.dart';
import '../models/order/mr_order.dart';
import '../services/chemist_shop/asm_chemist_shop_services.dart';
import '../services/chemist_shop/mr_chemist_shop_services.dart';
import '../services/distributor/distributor_services.dart';
import '../services/doctor_network/asm/asm_doctor_network_services.dart';
import '../services/doctor_network/mr/mr_doctor_network_services.dart';
import '../services/onboarding/asm_onboarding_services.dart';
import '../services/onboarding/mr_onboarding_services.dart';
import '../services/order/asm_order_services.dart';
import '../services/order/mr_order_services.dart';

class DashboardState {
  const DashboardState({
    required this.data,
    required this.selectedYear,
    this.isLoading = false,
    this.errorMessage,
  });

  final DashboardData data;
  final int selectedYear;
  final bool isLoading;
  final String? errorMessage;

  List<MonthlyOrderMetric> get selectedYearOrders {
    return data.orderTrendsByYear[selectedYear] ?? const [];
  }

  DashboardState copyWith({
    DashboardData? data,
    int? selectedYear,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DashboardState(
      data: data ?? this.data,
      selectedYear: selectedYear ?? this.selectedYear,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class DashboardNotifier extends Notifier<DashboardState> {
  final MROnboardingServices _mrService = MROnboardingServices();
  final ASMOnboardingServices _asmService = ASMOnboardingServices();
  final DistributorService _distributorService = DistributorService();
  final MRChemistShopServices _mrShopService = MRChemistShopServices();
  final ASMChemistShopServices _asmShopService = ASMChemistShopServices();
  final MRDoctorNetworkServices _mrDoctorService = MRDoctorNetworkServices();
  final ASMDoctorNetworkServices _asmDoctorService = ASMDoctorNetworkServices();
  final MROrderServices _mrOrderService = MROrderServices();
  final ASMOrderServices _asmOrderService = ASMOrderServices();

  @override
  DashboardState build() {
    Future.microtask(loadDashboard);
    return DashboardState(
      data: DashboardData.empty(),
      selectedYear: DateTime.now().year,
      isLoading: true,
    );
  }

  void setOrderYear(int year) {
    if (!state.data.availableYears.contains(year)) {
      return;
    }
    state = state.copyWith(selectedYear: year);
  }

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true, clearError: true);

    final errors = <String>[];

    final mrsFuture = _safeFetch<MR>(
      _mrService.getAllMR,
      errors,
      'MRs',
    );
    final asmsFuture = _safeFetch<ASM>(
      _asmService.getAllASM,
      errors,
      'ASMs',
    );
    final distributorsFuture = _safeFetch<Distributor>(
      _distributorService.getAllDistributors,
      errors,
      'Distributors',
    );
    final mrShopsFuture = _safeFetch<MRChemistShop>(
      _mrShopService.getAllShops,
      errors,
      'MR Chemist Shops',
    );
    final asmShopsFuture = _safeFetch<ASMChemistShop>(
      _asmShopService.getAllASMShops,
      errors,
      'ASM Chemist Shops',
    );
    final mrDoctorsFuture = _safeFetch<MRDoctorNetwork>(
      _mrDoctorService.getAllDoctors,
      errors,
      'MR Doctors',
    );
    final asmDoctorsFuture = _safeFetch<ASMDoctorNetwork>(
      _asmDoctorService.getAllDoctors,
      errors,
      'ASM Doctors',
    );
    final mrOrdersFuture = _safeFetch<MROrder>(
      _mrOrderService.getAllMROrders,
      errors,
      'MR Orders',
    );
    final asmOrdersFuture = _safeFetch<ASMOrder>(
      () => _asmOrderService.getAllASMOrders(),
      errors,
      'ASM Orders',
    );

    final mrs = await mrsFuture;
    final asms = await asmsFuture;
    final distributors = await distributorsFuture;
    final mrShops = await mrShopsFuture;
    final asmShops = await asmShopsFuture;
    final mrDoctors = await mrDoctorsFuture;
    final asmDoctors = await asmDoctorsFuture;
    final mrOrders = await mrOrdersFuture;
    final asmOrders = await asmOrdersFuture;

    final orderTrendsByYear = _buildOrderTrends([
      ...mrOrders.map((o) => o.orderDate),
      ...asmOrders.map((o) => o.orderDate),
    ]);

    final data = DashboardData(
      totalMr: mrs.length,
      totalAsm: asms.length,
      totalDistributors: distributors.length,
      totalChemistShops: mrShops.length + asmShops.length,
      totalDoctors: mrDoctors.length + asmDoctors.length,
      mrRegionCounts: _countByRegion(mrs.map((mr) => mr.headquarterAssigned)),
      asmRegionCounts: _countByRegion(asms.map((asm) => asm.headquarterAssigned)),
      distributorRegionCounts: _countByRegion(
        distributors.map((d) => d.distLocation),
      ),
      orderTrendsByYear: orderTrendsByYear,
    );

    final years = data.availableYears;
    final selectedYear = years.contains(state.selectedYear)
        ? state.selectedYear
        : (years.isNotEmpty ? years.last : DateTime.now().year);

    state = state.copyWith(
      data: data,
      selectedYear: selectedYear,
      isLoading: false,
      errorMessage: errors.isEmpty
          ? null
          : 'Failed to load: ${errors.join(', ')}',
    );
  }

  Future<List<T>> _safeFetch<T>(
    Future<List<T>> Function() fetcher,
    List<String> errors,
    String label,
  ) async {
    try {
      return await fetcher();
    } catch (_) {
      errors.add(label);
      return <T>[];
    }
  }

  List<RegionMetric> _countByRegion(Iterable<String?> regions) {
    final counts = <String, int>{};
    for (final raw in regions) {
      final trimmed = raw?.trim() ?? '';
      final key = trimmed.isEmpty ? 'Unassigned' : trimmed;
      counts[key] = (counts[key] ?? 0) + 1;
    }

    final metrics = counts.entries
        .map((e) => RegionMetric(region: e.key, count: e.value))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    return metrics;
  }

  Map<int, List<MonthlyOrderMetric>> _buildOrderTrends(List<DateTime> dates) {
    if (dates.isEmpty) {
      final currentYear = DateTime.now().year;
      return {
        currentYear: [
          for (var m = 1; m <= 12; m++)
            MonthlyOrderMetric(month: m, totalOrders: 0),
        ],
      };
    }

    final grouped = <int, Map<int, int>>{};
    for (final date in dates) {
      final yearMap = grouped.putIfAbsent(date.year, () => <int, int>{});
      yearMap[date.month] = (yearMap[date.month] ?? 0) + 1;
    }

    return {
      for (final entry in grouped.entries)
        entry.key: [
          for (var m = 1; m <= 12; m++)
            MonthlyOrderMetric(month: m, totalOrders: entry.value[m] ?? 0),
        ],
    };
  }
}
