import 'package:animate_do/animate_do.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../models/house.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:html' if (dart.library.io) '../../utils/web_stub.dart' as html;

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final houses = appState.houses;

    // Calculate scores
    final houseScores = <House, int>{};
    int maxScore = 0;
    for (var house in houses) {
      final score = appState.getHouseScore(house.id);
      houseScores[house] = score;
      if (score > maxScore) maxScore = score;
    }

    // Sort for top house
    final sortedHouses = houseScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    final topHouse = sortedHouses.isNotEmpty ? sortedHouses.first.key : null;
    final topScore = sortedHouses.isNotEmpty ? sortedHouses.first.value : 0;

    return Scaffold(
      backgroundColor: Colors.transparent, // Let shell background show
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FadeInDown(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Dashboard', style: AppTheme.titleLarge),
                  FilledButton.icon(
                    icon: const Icon(Icons.download),
                    label: const Text('Export Excel'),
                    onPressed: () async {
                      final bytes = await appState.exportDataToExcel();
                      if (bytes != null) {
                        if (kIsWeb) {
                          final base64 = base64Encode(bytes);
                          final anchor = html.AnchorElement(
                            href: 'data:application/octet-stream;base64,$base64',
                          )..setAttribute('download', 'SportsMeetData.xlsx')..click();
                        } else {
                          // Standard path-based saving would go here for Desktop
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Export functionality only implemented for Web in this demo'))
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Summary Cards
            Row(
              children: [
                Expanded(
                  child: FadeInLeft(
                    delay: const Duration(milliseconds: 200),
                    child: _SummaryCard(
                      title: 'Leading House',
                      value: topHouse?.name ?? 'N/A',
                      subValue: '$topScore Points',
                      icon: Icons.emoji_events,
                      color: Colors.amber,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FadeInUp(
                     delay: const Duration(milliseconds: 300),
                    child: _SummaryCard(
                      title: 'Total Events',
                      value: appState.events.length.toString(),
                      icon: Icons.sports,
                      color: Colors.blueAccent,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FadeInRight(
                     delay: const Duration(milliseconds: 400),
                    child: _SummaryCard(
                      title: 'Participants',
                      // Rough estimate or need a real count
                      value: appState.results.map((r) => r.studentName).toSet().length.toString(),
                      icon: Icons.people,
                      color: Colors.greenAccent,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Chart Section
            FadeInUp(
              delay: const Duration(milliseconds: 600),
              child: Container(
                height: 400,
                padding: const EdgeInsets.all(24),
                decoration: AppTheme.glassDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('House Points', style: AppTheme.titleMedium),
                    const SizedBox(height: 24),
                    Expanded(
                      child: houses.isEmpty
                          ? const Center(child: Text('No houses added'))
                          : BarChart(
                              BarChartData(
                                alignment: BarChartAlignment.spaceAround,
                                maxY: (maxScore > 0 ? maxScore * 1.2 : 10).toDouble(),
                                barTouchData: BarTouchData(
                                  enabled: true,
                                  touchTooltipData: BarTouchTooltipData(
                                    getTooltipColor: (group) => Theme.of(context).cardColor,
                                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                      return BarTooltipItem(
                                        '${houses[groupIndex].name}\n',
                                        const TextStyle(fontWeight: FontWeight.bold),
                                        children: [
                                          TextSpan(
                                            text: rod.toY.toInt().toString(),
                                            style: TextStyle(color: Theme.of(context).primaryColor),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                                titlesData: FlTitlesData(
                                  show: true,
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (value, meta) {
                                        if (value.toInt() >= 0 && value.toInt() < houses.length) {
                                          return Padding(
                                            padding: const EdgeInsets.only(top: 8.0),
                                            child: Text(
                                              houses[value.toInt()].name,
                                              style: const TextStyle(fontSize: 12),
                                            ),
                                          );
                                        }
                                        return const SizedBox();
                                      },
                                    ),
                                  ),
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                                  ),
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                ),
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: false,
                                  getDrawingHorizontalLine: (value) => FlLine(
                                    color: Theme.of(context).dividerColor.withOpacity(0.1),
                                    strokeWidth: 1,
                                  ),
                                ),
                                borderData: FlBorderData(show: false),
                                barGroups: houses.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final house = entry.value;
                                  return BarChartGroupData(
                                    x: index,
                                    barRods: [
                                      BarChartRodData(
                                        toY: (houseScores[house] ?? 0).toDouble(),
                                        color: Colors.primaries[index % Colors.primaries.length],
                                        width: 30,
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subValue;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    this.subValue,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.glassDecoration(context),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).hintColor)),
              const SizedBox(height: 4),
              Text(value, style: AppTheme.titleMedium),
              if (subValue != null)
                Text(subValue!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color)),
            ],
          ),
        ],
      ),
    );
  }
}
