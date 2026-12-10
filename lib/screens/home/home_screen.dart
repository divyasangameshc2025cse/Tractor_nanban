import 'dart:io';
import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/formatters.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../more/profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final profileImagePath = provider.profileImagePath;
    final hasProfileImage = provider.hasProfileImageFile;

    return Scaffold(
      appBar: CustomAppBar(
        trailing: IconButton(
          icon: hasProfileImage
              ? Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                    image: DecorationImage(
                      image: FileImage(File(profileImagePath)),
                      fit: BoxFit.cover,
                    ),
                  ),
                )
              : const Icon(Icons.account_circle_outlined, color: Colors.white, size: 28),
          tooltip: 'Profile',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          },
        ),
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final s = provider.strings;
          final buckets = provider.getChartBuckets();
          final maxHoursRaw = buckets.fold<double>(0, (m, b) => max(m, b.runHours));
          final maxAmountRaw = buckets.fold<double>(0, (m, b) => max(m, b.amountRupees));

          final maxHours = max(8.0, (maxHoursRaw / 2).ceil() * 2.0);
          final maxAmount = max(8000.0, (maxAmountRaw / 2000).ceil() * 2000.0);

          return RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: provider.refreshAll,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top 2 summary cards
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryMetricCard(
                          title: s.receivedAmount,
                          titleColor: AppColors.earningsGreen,
                          value: Formatters.formatPaise(provider.totalAmountEarnedPaise),
                          valueColor: AppColors.earningsGreen,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _SummaryMetricCard(
                          title: s.pendingAmount,
                          titleColor: AppColors.pendingRed,
                          value: Formatters.formatPaise(provider.pendingAmountPaise),
                          valueColor: AppColors.pendingRed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Total Run Time Card
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderLight),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.shadowColor,
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.totalRunTime,
                          style: const TextStyle(
                            color: AppColors.accentYellow,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.accentYellow, width: 2),
                                color: AppColors.accentYellow.withValues(alpha: 0.08),
                              ),
                              child: const Icon(
                                Icons.history_toggle_off_rounded,
                                color: AppColors.accentYellow,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 18),
                            Text(
                              Formatters.formatHoursDecimal(provider.totalRunTimeMinutes),
                              style: const TextStyle(
                                color: AppColors.accentYellow,
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              s.hrs,
                              style: const TextStyle(
                                color: AppColors.accentYellow,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Weekly Run Time & Earnings Chart Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderLight),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.shadowColor,
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _chartTitle(provider.chartFilter, s),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryText,
                                ),
                              ),
                            ),
                            _ChartFilterSegmented(
                              selected: provider.chartFilter,
                              onSelected: provider.setChartFilter,
                              strings: s,
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        RepaintBoundary(
                          child: SizedBox(
                            height: 220,
                            child: _CombinedRunTimeEarningsChart(
                              buckets: buckets,
                              maxHours: maxHours,
                              maxAmount: maxAmount,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: AppColors.darkGreen,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              s.chartRunTimeLegend,
                              style: const TextStyle(fontSize: 12, color: AppColors.primaryText),
                            ),
                            const SizedBox(width: 18),
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: AppColors.accentYellow,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              s.chartAmountLegend,
                              style: const TextStyle(fontSize: 12, color: AppColors.primaryText),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _chartTitle(ChartFilter filter, AppStrings s) {
    switch (filter) {
      case ChartFilter.day:
        return s.dailyChartTitle;
      case ChartFilter.week:
        return s.weeklyChartTitle;
      case ChartFilter.month:
        return s.monthlyChartTitle;
    }
  }
}

class _SummaryMetricCard extends StatelessWidget {
  final String title;
  final Color titleColor;
  final String value;
  final Color valueColor;

  const _SummaryMetricCard({
    required this.title,
    required this.titleColor,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: titleColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartFilterSegmented extends StatelessWidget {
  final ChartFilter selected;
  final ValueChanged<ChartFilter> onSelected;
  final AppStrings strings;

  const _ChartFilterSegmented({
    required this.selected,
    required this.onSelected,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0xFFEEEEEE),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pill(strings.filterDay, ChartFilter.day),
          _pill(strings.filterWeek, ChartFilter.week),
          _pill(strings.filterMonth, ChartFilter.month),
        ],
      ),
    );
  }

  Widget _pill(String label, ChartFilter filter) {
    final isSelected = selected == filter;
    return GestureDetector(
      onTap: () => onSelected(filter),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.primaryText,
          ),
        ),
      ),
    );
  }
}

class _CombinedRunTimeEarningsChart extends StatelessWidget {
  final List<ChartBucket> buckets;
  final double maxHours;
  final double maxAmount;

  const _CombinedRunTimeEarningsChart({
    required this.buckets,
    required this.maxHours,
    required this.maxAmount,
  });

  @override
  Widget build(BuildContext context) {
    final barGroups = List.generate(buckets.length, (i) {
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: buckets[i].runHours,
            color: AppColors.darkGreen,
            width: buckets.length <= 6 ? 24 : 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    });

    // Normalize earnings onto the [0, maxHours] Y-axis so both series share the chart cleanly.
    final lineSpots = List.generate(buckets.length, (i) {
      final normalizedY = maxAmount > 0 ? (buckets[i].amountRupees / maxAmount) * maxHours : 0.0;
      return FlSpot(i.toDouble(), normalizedY.clamp(0.0, maxHours));
    });

    return Stack(
      children: [
        BarChart(
          BarChartData(
            maxY: maxHours,
            minY: 0,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: maxHours / 4,
              getDrawingHorizontalLine: (value) => const FlLine(
                color: Color(0xFFE5E5E5),
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
            ),
            borderData: FlBorderData(
              show: true,
              border: const Border(
                bottom: BorderSide(color: Color(0xFFD0D0D0)),
                left: BorderSide(color: Color(0xFFD0D0D0)),
                right: BorderSide(color: Color(0xFFD0D0D0)),
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  interval: maxHours / 4,
                  getTitlesWidget: (val, meta) => Text(
                    val == 0 ? '0' : '${val.toStringAsFixed(0)}h',
                    style: const TextStyle(fontSize: 10.5, color: AppColors.secondaryText),
                  ),
                ),
              ),
              rightTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 36,
                  interval: maxHours / 4,
                  getTitlesWidget: (val, meta) {
                    final rupees = (val / maxHours) * maxAmount;
                    final label = rupees == 0 ? '0' : '${(rupees / 1000).toStringAsFixed(0)}k';
                    return Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        label,
                        style: const TextStyle(fontSize: 10.5, color: AppColors.secondaryText),
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 26,
                  getTitlesWidget: (val, meta) {
                    final idx = val.toInt();
                    if (idx < 0 || idx >= buckets.length) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        buckets[idx].label,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barTouchData: BarTouchData(
              enabled: true,
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  final b = buckets[groupIndex];
                  return BarTooltipItem(
                    '${b.label}\n${b.runHours.toStringAsFixed(2)} hrs\n${Formatters.formatPaise((b.amountRupees * 100).round())}',
                    const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                  );
                },
              ),
            ),
            barGroups: barGroups,
          ),
        ),
        IgnorePointer(
          child: Padding(
            padding: const EdgeInsets.only(left: 30, right: 36, bottom: 26),
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxHours,
                minX: -0.5,
                maxX: buckets.length - 0.5,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: const FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: lineSpots,
                    isCurved: false,
                    color: AppColors.accentYellow,
                    barWidth: 2.5,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                        radius: 4,
                        color: AppColors.accentYellow,
                        strokeWidth: 1.5,
                        strokeColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

