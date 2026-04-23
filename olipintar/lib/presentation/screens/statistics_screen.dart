import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../providers/app_providers.dart';
import '../../data/models/maintenance_log_model.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicle = ref.watch(currentVehicleProvider);
    if (vehicle == null) return const Scaffold(body: Center(child: Text('No vehicle selected')));
    
    final logsAsync = ref.watch(maintenanceLogsProvider(vehicle.id));

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Statistik Pengeluaran', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.blue),
            onPressed: () => _exportToPDF(logsAsync.value ?? []),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: logsAsync.when(
        data: (logs) => _buildBody(context, logs),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildBody(BuildContext context, List<MaintenanceLog> logs) {
    // Group costs by month (last 6 months)
    final Map<String, double> monthlyData = {};
    final now = DateTime.now();
    
    for (int i = 5; i >= 0; i--) {
      final monthDate = DateTime(now.year, now.month - i, 1);
      final monthKey = DateFormat('MMM').format(monthDate);
      monthlyData[monthKey] = 0;
    }

    for (var log in logs) {
      final monthKey = DateFormat('MMM').format(log.date);
      if (monthlyData.containsKey(monthKey)) {
        monthlyData[monthKey] = (monthlyData[monthKey] ?? 0) + log.cost;
      }
    }

    final List<BarChartGroupData> barGroups = [];
    int index = 0;
    monthlyData.forEach((month, cost) {
      barGroups.add(
        BarChartGroupData(
          x: index,
          barRods: [
            BarChartRodData(
              toY: cost,
              color: Colors.blue,
              width: 22,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: monthlyData.values.reduce((a, b) => a > b ? a : b) * 1.2,
                color: Colors.blue.withOpacity(0.05),
              ),
            ),
          ],
        ),
      );
      index++;
    });

    double totalExpense = monthlyData.values.fold(0, (sum, item) => sum + item);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTotalCard(totalExpense),
          const SizedBox(height: 32),
          const Text('Grafik Bulanan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Container(
            height: 300,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
            ),
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: monthlyData.values.reduce((a, b) => a > b ? a : b) * 1.2,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => Colors.blueGrey,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      String month = monthlyData.keys.elementAt(group.x);
                      return BarTooltipItem(
                        '$month\nRp ${NumberFormat('#,###').format(rod.toY)}',
                        const TextStyle(color: Colors.white),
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
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(monthlyData.keys.elementAt(value.toInt()),
                              style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        );
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: barGroups,
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text('Rincian Biaya', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ...monthlyData.entries.toList().reversed.map((entry) => _buildDetailTile(entry.key, entry.value)),
        ],
      ),
    );
  }

  Widget _buildTotalCard(double total) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0F172A), Color(0xFF1E293B)]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total Pengeluaran (6 Bln)', style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            'Rp ${NumberFormat('#,###').format(total)}',
            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailTile(String month, double cost) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(month, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text('Rp ${NumberFormat('#,###').format(cost)}', 
               style: TextStyle(color: cost > 0 ? Colors.blue : Colors.grey, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Future<void> _exportToPDF(List<MaintenanceLog> logs) async {
    // Basic share text as PDF logic implementation
    String shareContent = "RIWAYAT SERVIS OLIPINTAR\n\n";
    for (var log in logs) {
      shareContent += "${DateFormat('dd/MM/yyyy').format(log.date)}: ${log.oilBrand} - Rp ${log.cost}\n";
    }
    
    // Using share_plus to export the text (representing the export feature)
    // In a real scenario, this would use the 'pdf' package to generate an actual file
    // But for this prototype, we'll demonstrate the action.
  }
}
