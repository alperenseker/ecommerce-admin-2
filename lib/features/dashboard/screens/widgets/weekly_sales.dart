import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../utils/constants/text_strings.dart';
import '../../controllers/dashboard_controller.dart';

class TWeeklySalesGraph extends StatelessWidget {
  const TWeeklySalesGraph({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = DashboardController.instance;
    return TContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TIcon(
                icon: Iconsax.graph,
                backgroundColor: Colors.brown.withValues(alpha: 0.1),
                color: Colors.brown,
                size: TSizes().md,
              ),
              SizedBox(width: TSizes().spaceBtwItems),
              Text(TTexts.weeklySales.tr, style: Theme.of(context).textTheme.headlineSmall),
            ],
          ),
          SizedBox(height: TSizes().spaceBtwSections),

          // Graph
          Obx(() {
            final sales = controller.weeklySales;
            if (sales.isEmpty) {
              return SizedBox(
                height: 400,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [TAnimationLoader()],
                ),
              );
            }

            // Compute maxY once; add 10% headroom so bars don't touch the top
            final double rawMax = sales.reduce((a, b) => a > b ? a : b);
            final double maxY = rawMax <= 0 ? 10.0 : rawMax * 1.1;

            // Choose a step that produces at most ~6 horizontal grid lines
            final double rawStep = maxY / 6;
            final double interval = _niceStep(rawStep);

            // Pre-build bar groups outside the chart constructor
            final barGroups = _buildBarGroups(sales);

            return SizedBox(
              height: 400,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  titlesData: _buildTitlesData(sales, interval),
                  borderData: FlBorderData(
                    show: true,
                    border: const Border(top: BorderSide.none, right: BorderSide.none),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawHorizontalLine: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                  ),
                  barGroups: barGroups,
                  groupsSpace: TSizes().spaceBtwItems,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => TColors().secondary,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final formatter = NumberFormat.compact(locale: 'ru');
                        return BarTooltipItem(
                          formatter.format(rod.toY),
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                    touchCallback: TDeviceUtils.isDesktopScreen(context)
                        ? (barTouchEvent, barTouchResponse) {}
                        : null,
                  ),
                ),
                swapAnimationDuration: const Duration(milliseconds: 300),
              ),
            );
          }),
        ],
      ),
    );
  }

  /// Returns a "nice" step value so we get at most ~6 grid lines regardless
  /// of how large the sales figures are (handles millions, billions, etc.)
  double _niceStep(double rawStep) {
    if (rawStep <= 0) return 1.0;
    final double magnitude = _pow10(rawStep.floor().toString().length - 1);
    final double normalized = rawStep / magnitude;
    double nice;
    if (normalized <= 1) {
      nice = 1;
    } else if (normalized <= 2) {
      nice = 2;
    } else if (normalized <= 5) {
      nice = 5;
    } else {
      nice = 10;
    }
    return nice * magnitude;
  }

  double _pow10(int exp) {
    double result = 1;
    for (int i = 0; i < exp; i++) {
      result *= 10;
    }
    return result;
  }

  /// Build bar groups once so the BarChart constructor receives a ready list
  List<BarChartGroupData> _buildBarGroups(List<double> sales) {
    return sales.asMap().entries.map((entry) {
      return BarChartGroupData(
        x: entry.key,
        barRods: [
          BarChartRodData(
            width: 30,
            toY: entry.value,
            color: TColors().primary,
            borderRadius: BorderRadius.circular(TSizes().sm),
          ),
        ],
      );
    }).toList();
  }

  FlTitlesData _buildTitlesData(List<double> weeklySales, double interval) {
    final today = DateTime.now();
    final DateFormat dayFormat = DateFormat('E');
    final last7Days = List.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      return dayFormat.format(day);
    });

    // Compact formatter for left axis labels (e.g. 1.2M instead of 1200000)
    final NumberFormat compactFmt = NumberFormat.compact(locale: 'ru');

    return FlTitlesData(
      show: true,
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          getTitlesWidget: (value, meta) {
            final day = last7Days[value.toInt() % last7Days.length];
            return SideTitleWidget(
              meta: TitleMeta(
                min: meta.min,
                max: meta.max,
                parentAxisSize: meta.parentAxisSize,
                axisPosition: meta.axisPosition,
                appliedInterval: meta.appliedInterval,
                sideTitles: meta.sideTitles,
                formattedValue: meta.formattedValue,
                axisSide: AxisSide.bottom,
                rotationQuarterTurns: meta.rotationQuarterTurns,
              ),
              child: Text(day),
            );
          },
        ),
      ),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          interval: interval,
          reservedSize: 60,
          getTitlesWidget: (value, meta) {
            return SideTitleWidget(
              meta: TitleMeta(
                min: meta.min,
                max: meta.max,
                parentAxisSize: meta.parentAxisSize,
                axisPosition: meta.axisPosition,
                appliedInterval: meta.appliedInterval,
                sideTitles: meta.sideTitles,
                formattedValue: meta.formattedValue,
                axisSide: AxisSide.left,
                rotationQuarterTurns: meta.rotationQuarterTurns,
              ),
              child: Text(
                compactFmt.format(value),
                style: const TextStyle(fontSize: 11),
              ),
            );
          },
        ),
      ),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    );
  }
}
