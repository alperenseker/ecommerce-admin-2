import 'package:cwt_ecommerce_admin_panel/utils/constants/currency.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../utils/constants/text_strings.dart';
import '../../controllers/dashboard_controller.dart';
import '../../models/source_stats_model.dart';

/// Faz 24 — **şirket kırılımı**: ciro / sipariş sayısı şirket başına.
///
/// Marketplace'i yöneten kişinin dashboard'da ilk isteyeceği görünüm bu.
/// **Yalnız `superAdmin`'e** çiziliyor (`DashboardController.showSourceBreakdown`):
/// normal admin — birden çok şirkete atanmış olsa bile — marketplace'in
/// tamamını yöneten kişi değil.
///
/// Not: gizlemek güvenlik değildir, sunucu zaten kapsamla süzüyor
/// (`GET /api/order-stats/by-source` bir `admin`'e yalnız kendi şirketlerinin
/// satırını döndürür). Buradaki kural bir görünüm kararıdır.
class DashboardSourceBreakdown extends StatelessWidget {
  const DashboardSourceBreakdown({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = DashboardController.instance;

    return Obx(() {
      if (!controller.showSourceBreakdown) return const SizedBox.shrink();

      final rows = controller.sourceStats;
      final totalRevenue = rows.fold<double>(0, (sum, r) => sum + r.totalRevenue);

      return TContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TIcon(
                  icon: Icons.pie_chart_outline,
                  backgroundColor: Colors.teal.withValues(alpha: 0.1),
                  color: Colors.teal,
                  size: TSizes().md,
                ),
                SizedBox(width: TSizes().spaceBtwItems),
                Expanded(
                  child: Text(
                    TTexts.dashboardCompanyBreakdown.tr,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
              ],
            ),
            SizedBox(height: TSizes().xs),
            Text(
              TTexts.dashboardBreakdownNote.tr,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            if (rows.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: TSizes().md),
                child: Text(TTexts.dashboardBreakdownEmpty.tr),
              )
            else
              // Dar ekranda (tablet/mobil düzen) tablo yatay kayar; taşıp
              // "RenderFlex overflow" vermesin.
              LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: DataTable(
                      columnSpacing: TSizes().spaceBtwItems * 2,
                      columns: [
                        DataColumn(label: Text(TTexts.scopeCompany.tr)),
                        DataColumn(label: Text(TTexts.totalOrders.tr), numeric: true),
                        DataColumn(label: Text(TTexts.soldProducts.tr), numeric: true),
                        DataColumn(label: Text(TTexts.salesTotal.tr), numeric: true),
                        DataColumn(label: Text(TTexts.dashboardShare.tr)),
                      ],
                      rows: rows
                          .map((row) => _buildRow(context, row, totalRevenue))
                          .toList(),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  DataRow _buildRow(BuildContext context, SourceStatsModel row, double totalRevenue) {
    final controller = DashboardController.instance;
    final share = totalRevenue <= 0 ? 0.0 : row.totalRevenue / totalRevenue;

    return DataRow(
      cells: [
        DataCell(
          // Şirketi olmayan (eski) siparişler tek satırda toplanıyor; rozet
          // yerine gri "Şirketsiz" etiketi çıkıyor.
          row.isUnassigned
              ? controller.scope.sourceChip(null, fallback: TTexts.orderLegacyNoCompany.tr)
              : controller.scope.sourceChip(row.erpSourceId, fallback: row.displayName),
        ),
        DataCell(Text('${row.totalOrders}')),
        DataCell(Text('${row.totalItemsSold}')),
        DataCell(Text(AppCurrency.format(row.totalRevenue))),
        DataCell(
          SizedBox(
            width: 140,
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(TSizes().borderRadiusSm),
                    child: LinearProgressIndicator(
                      value: share,
                      minHeight: 8,
                      backgroundColor: Colors.grey.withValues(alpha: 0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        row.isUnassigned
                            ? Colors.grey
                            : controller.scope.sourceColor(row.erpSourceId),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: TSizes().sm),
                Text('${(share * 100).toStringAsFixed(0)}%'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
