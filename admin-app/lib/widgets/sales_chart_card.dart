import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';

class SalesChartCard extends StatelessWidget {
  final List<SalesPoint> points;

  const SalesChartCard({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    final maxRevenue = points.fold<double>(
      100.0,
      (prev, p) => math.max(prev, p.revenue),
    );
    final totalWeekRevenue = points.fold<double>(0.0, (sum, p) => sum + p.revenue);
    final totalWeekOrders = points.fold<int>(0, (sum, p) => sum + p.orders);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '7-Day Sales Trend',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$totalWeekOrders orders · ₹${totalWeekRevenue.toStringAsFixed(0)} volume',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.greenSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Last 7 Days',
                    style: TextStyle(
                      color: AppTheme.greenPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 140,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: points.map((p) {
                  final ratio = maxRevenue > 0 ? (p.revenue / maxRevenue).clamp(0.06, 1.0) : 0.06;
                  final barHeight = p.revenue > 0 ? (92 * ratio).clamp(12.0, 92.0) : 8.0;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            p.orders > 0 ? '${p.orders}' : '-',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: p.orders > 0 ? AppTheme.greenPrimary : AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            height: barHeight,
                            width: 22,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: p.revenue > 0
                                    ? const [AppTheme.greenPrimary, Color(0xFF34D399)]
                                    : [Colors.grey.withValues(alpha: 0.25), Colors.grey.withValues(alpha: 0.15)],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            p.label,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
