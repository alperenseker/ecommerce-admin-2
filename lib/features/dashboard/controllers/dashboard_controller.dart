import 'package:cwt_ecommerce_admin_panel/features/dashboard/models/order_stats_by_status_model.dart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../data/repositories/stats/order_stats_repository.dart';
import '../../../utils/constants/text_strings.dart';
import '../../erp_management/controllers/app_scope_controller.dart';
import '../../personalization/controllers/user_controller.dart';
import '../../product_management/controllers/order/order_controller.dart';
import '../models/order_stats_model.dart';
import '../models/source_stats_model.dart';

/// Dashboard — **şirket bağlamlı** özet (Faz 24).
///
/// Faz 24'e kadar bu ekran her admine **herkesin cirosunu** gösteriyordu:
/// `order-stats` uçlarında ne rol ne kapsam kontrolü vardı (Faz 18 kapattı) ve
/// panel hiçbir şirket filtresi göndermiyordu.
///
/// Bugünkü kural:
/// * daralma **sunucuda** (Faz 18 kapsamı) — panel kapsamı yeniden uygulamaz;
/// * [AppScopeController.filterSourceId] yalnız **superAdmin'in** şirket
///   seçicisidir ve kapsamın *üstüne* biner;
/// * şirket seçimi değişince bütün sayılar baştan çekilir.
class DashboardController extends GetxController {
  // Singleton instance — registered via Get.lazyPut in GeneralBindings
  static DashboardController get instance => Get.find<DashboardController>();

  // Injected dependencies
  final OrderController orderController = Get.find<OrderController>();
  final OrderStatsRepository orderStatsRepository = Get.find<OrderStatsRepository>();

  /// Faz 24 — oturumun şirket bağlamı (şirket adı, superAdmin filtresi).
  final AppScopeController scope = Get.find<AppScopeController>();

  // Reactive fields
  final RxMap<OrderStatus, int> orderStatusData = <OrderStatus, int>{}.obs;
  final RxMap<OrderStatus, double> totalAmounts = <OrderStatus, double>{}.obs;

  // Stats for various time periods
  final Rx<OrderStatsModel> recentYearStats = OrderStatsModel.empty().obs;
  final Rx<OrderStatsModel> lastYearStats = OrderStatsModel.empty().obs;
  final Rx<OrderStatsModel> recentMonthStats = OrderStatsModel.empty().obs;
  final Rx<OrderStatsModel> lastMonthStats = OrderStatsModel.empty().obs;
  final Rx<OrderStatsModel> weeklyStats = OrderStatsModel.empty().obs;

  final Rx<OrderStatsByStatusModel> orderStatusStat = OrderStatsByStatusModel.empty().obs;

  /// Faz 24 — şirket kırılımı (yalnız superAdmin ekranda görüyor; uç zaten
  /// kapsamla süzülü döndüğü için `admin` çağırsa da kendi şirketlerini alır).
  final RxList<SourceStatsModel> sourceStats = <SourceStatsModel>[].obs;

  // Weekly sales data
  final RxList<double> weeklySales = List<double>.filled(7, 0.0).obs;

  // Percentages
  final Rx<double> revenuePercentage = 0.0.obs;
  final Rx<double> averagePercentage = 0.0.obs;
  final Rx<double> ordersPercentage = 0.0.obs;
  final Rx<double> soldProductsPercentage = 0.0.obs;

  /// Yükleniyor mu — şirket değiştirildiğinde eski sayılar dururken kartların
  /// "eski şirketin verisi" sanılmaması için.
  final RxBool isLoading = false.obs;

  /// Şirket seçimini dinleyen worker (superAdmin'in üst çubuk seçicisi).
  Worker? _scopeWorker;

  /// Kimlik (dolayısıyla **rol**) geldiğinde tetiklenen worker.
  Worker? _userWorker;

  @override
  void onInit() {
    super.onInit();
    _fetchInitialStats();

    // Şirket seçimi değişince bütün sayılar baştan çekilir; aksi hâlde
    // kartlar önceki şirketin cirosunu göstermeye devam ederdi.
    _scopeWorker = ever<String?>(scope.selectedSourceId, (_) => refreshStats());

    // Rol asenkron geliyor: ilk çekimde `isSuperAdmin` henüz false olabilir ve
    // şirket kırılımı hiç istenmez. Kimlik oturunca yalnız kırılım tazeleniyor
    // (kartlar ve grafik kapsamlı olduğu için rolden etkilenmiyor).
    _userWorker = ever<dynamic>(
      UserController.instance.user,
      (_) => _fetchSourceStats(DateTime.now()),
    );
  }

  @override
  void onClose() {
    _scopeWorker?.dispose();
    _userWorker?.dispose();
    super.onClose();
  }

  /// Dışarıdan tazeleme (şirket seçimi, "yenile" düğmesi).
  Future<void> refreshStats() => _fetchInitialStats();

  // ── Dönem sınırları ─────────────────────────────────────────────────────
  //
  // Üst sınır **hariç** (`endDate` API'de `<` ile uygulanıyor): iki dönem
  // sınırda çakışmasın. Faz 24'ten önce kartlar dönem bilgisi HİÇ
  // göndermiyordu — `fetchSingleItem('yearly_2026')` kimliği yok sayıp genel
  // toplamı döndürüyordu, yani "bu yıl" ile "geçen yıl" aynı sayıydı ve dört
  // yüzde göstergesi de her zaman %0 çıkıyordu.

  DateTime _startOfYear(int year) => DateTime(year, 1, 1);
  DateTime _startOfMonth(int year, int month) => DateTime(year, month, 1);

  /// Fetch all required stats concurrently
  Future<void> _fetchInitialStats() async {
    final today = DateTime.now();
    try {
      isLoading.value = true;
      await Future.wait([
        _fetchYearlyStats(today),
        _fetchMonthlyStats(today),
        _fetchWeeklyStats(today),
        _fetchOrderStats(),
        _fetchSourceStats(today),
        // Sipariş listesi kendi denetleyicisinde zaten kapsamlı ve şirket
        // seçicisini dinliyor (Faz 22) — burada yalnız ilk doldurma yapılıyor.
        if (orderController.allItems.isEmpty) orderController.fetchItems(),
      ]);
      _calculateAllPercentages();
    } catch (e) {
      debugPrint('DashboardController: Error fetching stats: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _fetchOrderStats() async {
    orderStatusStat.value = await orderStatsRepository.fetchOrderStatsByStatus(
      erpSourceId: scope.filterSourceId,
    );
  }

  Future<void> _fetchYearlyStats(DateTime today) async {
    final results = await Future.wait([
      orderStatsRepository.fetchOrderStats(
        erpSourceId: scope.filterSourceId,
        start: _startOfYear(today.year),
        end: _startOfYear(today.year + 1),
      ),
      orderStatsRepository.fetchOrderStats(
        erpSourceId: scope.filterSourceId,
        start: _startOfYear(today.year - 1),
        end: _startOfYear(today.year),
      ),
    ]);
    recentYearStats.value = results[0];
    lastYearStats.value = results[1];
  }

  Future<void> _fetchMonthlyStats(DateTime today) async {
    final results = await Future.wait([
      orderStatsRepository.fetchOrderStats(
        erpSourceId: scope.filterSourceId,
        start: _startOfMonth(today.year, today.month),
        end: _startOfMonth(today.year, today.month + 1),
      ),
      orderStatsRepository.fetchOrderStats(
        erpSourceId: scope.filterSourceId,
        start: _startOfMonth(today.year, today.month - 1),
        end: _startOfMonth(today.year, today.month),
      ),
    ]);
    recentMonthStats.value = results[0];
    lastMonthStats.value = results[1];
  }

  Future<void> _fetchWeeklyStats(DateTime today) async {
    final fetches = List.generate(7, (i) {
      final day = today.subtract(Duration(days: i));
      return orderStatsRepository.fetchDailyStats(
        day,
        erpSourceId: scope.filterSourceId,
      );
    });
    final results = await Future.wait(fetches);
    weeklySales.value = results
        .map((stats) => stats.totalRevenue)
        .toList()
        .reversed
        .toList()
        .cast<double>();
  }

  /// Şirket kırılımı — kartlarla **aynı dönem** (bu yıl), yoksa "kırılımın
  /// toplamı kartla tutmuyor" gibi görünürdü.
  Future<void> _fetchSourceStats(DateTime today) async {
    if (!showSourceBreakdown) {
      sourceStats.clear();
      return;
    }
    try {
      final rows = await orderStatsRepository.fetchStatsBySource(
        start: _startOfYear(today.year),
        end: _startOfYear(today.year + 1),
      );

      // Ciroya göre azalan; şirketsiz (eski) satır her zaman en sonda.
      rows.sort((a, b) {
        if (a.isUnassigned != b.isUnassigned) return a.isUnassigned ? 1 : -1;
        return b.totalRevenue.compareTo(a.totalRevenue);
      });
      sourceStats.assignAll(rows);
    } catch (e) {
      // Kırılım ikincil bir görünüm — düşerse dashboard'un geri kalanı
      // çalışmaya devam etsin.
      debugPrint('DashboardController: Error fetching source breakdown: $e');
      sourceStats.clear();
    }
  }

  // ── Şirket bağlamı ──────────────────────────────────────────────────────

  /// Şirket kırılımı gösterilsin mi? Faz 24 kararı: **yalnız superAdmin**.
  /// Normal admin (birden çok şirkete atanmış olsa bile) marketplace'in
  /// tamamını yöneten kişi değil; kırılım onun ekranında bir anlam taşımıyor.
  bool get showSourceBreakdown => scope.isSuperAdmin;

  /// Kartların altındaki bağlam etiketinin **şirket** kısmı:
  /// tek şirketli adminde şirketin adı, superAdmin'de "Tüm şirketler" ya da
  /// seçili şirket, çok şirketli adminde şirketlerinin adları.
  String get scopeLabel {
    if (scope.isSuperAdmin) {
      final selected = scope.selectedSourceId.value;
      if (selected == null || selected.isEmpty) return TTexts.scopeAllCompanies.tr;
      return scope.sourceName(selected);
    }

    if (scope.sources.isEmpty) return '';
    return scope.sources.map((s) => s.displayName).join(', ');
  }

  /// Kartların bağlam etiketi: "Fores — bu yıl".
  /// Şirket çözülemiyorsa (ataması olmayan admin) yalnız dönem yazılır.
  String get contextLabel {
    final company = scopeLabel;
    final period = TTexts.dashboardThisYear.tr;
    return company.isEmpty ? period : '$company — $period';
  }

  /// Ataması olmayan `admin` — bütün sayılar 0 gelir, bu bir hata değil
  /// (karar K4). Ekranda açıklaması gösteriliyor.
  bool get hasNoAssignment => scope.hasNoAssignment;

  void _calculateAllPercentages() {
    revenuePercentage.value = _calculatePercentage(
      recentYearStats.value.totalRevenue,
      lastYearStats.value.totalRevenue,
    );
    averagePercentage.value = _calculateAveragePercentage();
    ordersPercentage.value = _calculatePercentage(
      recentYearStats.value.totalOrders,
      lastYearStats.value.totalOrders,
    );
    soldProductsPercentage.value = _calculatePercentage(
      recentYearStats.value.totalItemsSold,
      lastYearStats.value.totalItemsSold,
    );
  }

  double _calculateAveragePercentage() {
    final currentAvg = recentYearStats.value.totalRevenue /
        (recentYearStats.value.totalOrders == 0 ? 1 : recentYearStats.value.totalOrders);
    final lastAvg = lastYearStats.value.totalRevenue /
        (lastYearStats.value.totalOrders == 0 ? 1 : lastYearStats.value.totalOrders);
    return _calculatePercentage(currentAvg, lastAvg);
  }

  double _calculatePercentage(var current, var previous) {
    if (current == 0 && previous == 0) return 0.0;
    if (previous == 0) return 100.0;
    return ((current - previous) / previous) * 100;
  }

  int getOrderCount(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return orderStatusStat.value.pending;
      case OrderStatus.processing:
        return orderStatusStat.value.processing;
      case OrderStatus.shipped:
        return orderStatusStat.value.shipped;
      case OrderStatus.delivered:
        return orderStatusStat.value.delivered;
      case OrderStatus.canceled:
        return orderStatusStat.value.canceled;
      case OrderStatus.returned:
        return orderStatusStat.value.returned;
      case OrderStatus.refunded:
        return orderStatusStat.value.refunded;
    }
  }

  int getTotalOrders() {
    return orderStatusStat.value.pending +
        orderStatusStat.value.processing +
        orderStatusStat.value.shipped +
        orderStatusStat.value.delivered +
        orderStatusStat.value.canceled +
        orderStatusStat.value.returned +
        orderStatusStat.value.refunded;
  }

  String getDisplayStatusName(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return TTexts.pending.tr;
      case OrderStatus.processing:
        return TTexts.processing.tr;
      case OrderStatus.shipped:
        return TTexts.shipped.tr;
      case OrderStatus.delivered:
        return TTexts.delivered.tr;
      case OrderStatus.canceled:
        return TTexts.cancelled.tr;
      case OrderStatus.returned:
        return TTexts.returned.tr;
      case OrderStatus.refunded:
        return TTexts.refunded.tr;
    }
  }
}
