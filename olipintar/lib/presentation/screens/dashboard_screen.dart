import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../providers/app_providers.dart';
import '../../data/models/vehicle_model.dart';
import '../../data/models/maintenance_log_model.dart';
import '../../data/services/notification_service.dart';
import '../widgets/skeleton_loader.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final vehicle = ref.watch(currentVehicleProvider);
    final vehiclesAsync = ref.watch(userVehiclesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Slate 100
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('OliPintar', style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w900, fontSize: 22)),
            if (vehicle != null) Text(vehicle.plateNumber, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.sos_rounded, color: Colors.redAccent),
            onPressed: () => context.push('/emergency'),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF0F172A)),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: vehiclesAsync.when(
        data: (vehicles) {
          if (vehicles.isEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/vehicle-setup'));
            return const Center(child: CircularProgressIndicator());
          }
          final current = vehicle ?? vehicles.first;
          return _buildBody(context, ref, current, vehicles);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (vehicle != null) {
            Navigator.push(context, MaterialPageRoute(builder: (context) => AddLogScreen(vehicle: vehicle)));
          }
        },
        backgroundColor: const Color(0xFF3B82F6),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
      ),
      child: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        color: Colors.white,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(icon: Icon(Icons.dashboard_rounded, color: _currentIndex == 0 ? Colors.blue : Colors.grey), onPressed: () => setState(() => _currentIndex = 0)),
            IconButton(icon: Icon(Icons.smart_toy_rounded, color: _currentIndex == 1 ? Colors.blue : Colors.grey), onPressed: () => context.push('/ai-chat')),
            const SizedBox(width: 48), // Space for FAB
            IconButton(icon: Icon(Icons.bar_chart_rounded, color: _currentIndex == 2 ? Colors.blue : Colors.grey), onPressed: () => context.push('/statistics')),
            IconButton(icon: Icon(Icons.settings_rounded, color: _currentIndex == 3 ? Colors.blue : Colors.grey), onPressed: () => context.push('/settings')),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, Vehicle vehicle, List<Vehicle> allVehicles) {
    final logsAsync = ref.watch(maintenanceLogsProvider(vehicle.id));

    return RefreshIndicator(
      onRefresh: () => ref.refresh(userVehiclesProvider.future),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildVehicleCard(context, ref, allVehicles, vehicle),
            const SizedBox(height: 24),
            
            logsAsync.when(
              data: (logs) => _buildFuelMeterGrid(context, vehicle, logs),
              loading: () => const LinearProgressIndicator(),
              error: (e, s) => const Text('Gagal memuat ringkasan'),
            ),
            
            const SizedBox(height: 24),
            _buildQuickActions(context, vehicle),
            
            const SizedBox(height: 24),
            _buildAIInsightSection(context, logsAsync),

            const SizedBox(height: 24),
            _buildAIPredictionSection(context, vehicle),
            
            const SizedBox(height: 24),
            _buildMultiPartTracking(context, vehicle),

            const SizedBox(height: 24),
            _buildCommonIssuesSection(context, vehicle),

            const SizedBox(height: 24),
            const Text('Kesehatan Oli', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
            const SizedBox(height: 12),
            _buildOilHealthCard(context, vehicle),
            
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Riwayat Terakhir', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                TextButton(onPressed: () {}, child: const Text('Semua')),
              ],
            ),
            logsAsync.when(
              data: (logs) => _buildMaintenanceList(context, logs),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Text('Error: $e'),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleCard(BuildContext context, WidgetRef ref, List<Vehicle> vehicles, Vehicle current) {
    return InkWell(
      onTap: () => _showVehiclePicker(context, ref, vehicles),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(current.type == VehicleType.car ? Icons.directions_car_rounded : Icons.motorcycle_rounded, color: Colors.blue),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${current.brand} ${current.model}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(current.plateNumber, style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                ],
              ),
            ),
            const Icon(Icons.unfold_more_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildFuelMeterGrid(BuildContext context, Vehicle vehicle, List<MaintenanceLog> logs) {
    double totalCost = logs.fold(0, (sum, item) => sum + item.cost);
    int totalKm = vehicle.lastOdometer;
    int lastServiceKm = logs.isNotEmpty ? logs.first.odometer : 0;

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.5,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      children: [
        _gridTile('Biaya Total', 'Rp ${NumberFormat('#,###').format(totalCost)}', Icons.account_balance_wallet_rounded, Colors.orange),
        _gridTile('Odometer', '${NumberFormat('#,###').format(totalKm)} KM', Icons.speed_rounded, Colors.blue),
        _gridTile('Terakhir Servis', '${NumberFormat('#,###').format(lastServiceKm)} KM', Icons.restore_rounded, Colors.green),
        _gridTile('Jenis Oli', logs.isNotEmpty ? logs.first.oilBrand : '-', Icons.opacity_rounded, Colors.purple),
      ],
    );
  }

  Widget _gridTile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 18, color: color),
          ),
          const Spacer(),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)))),
        ],
      ),
    );
  }

  Widget _buildAIInsightSection(BuildContext context, AsyncValue<List<MaintenanceLog>> logsAsync) {
    return logsAsync.when(
      data: (logs) {
        final lastAnalysis = logs.isNotEmpty ? logs.first.aiAnalysis : null;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Colors.indigo.shade800, Colors.indigo.shade600]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.indigo.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome, color: Colors.amberAccent, size: 18),
                  SizedBox(width: 8),
                  Text('Saran Mekanik Pintar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),
              MarkdownBody(
                data: lastAnalysis ?? "Input riwayat ganti oli untuk analisis AI.",
                styleSheet: MarkdownStyleSheet(
                  p: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                  strong: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  listBullet: const TextStyle(color: Colors.amberAccent),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox(),
      error: (e, s) => const SizedBox(),
    );
  }

  Widget _buildOilHealthCard(BuildContext context, Vehicle vehicle) {
    // Logic: Calculate health based on distance driven vs service interval
    // If no service history (lastServiceDate is null), we assume the user is starting from the setup odometer.
    final int nextKm = vehicle.nextServiceOdometer;
    final int currentKm = vehicle.lastOdometer;
    
    // We assume a default interval of 5000 KM if it's the first time
    const int defaultInterval = 5000;
    
    // Calculate how many KM are left
    final int remainingKm = nextKm - currentKm;
    
    // Calculate progress (0.0 to 1.0)
    // If remainingKm is 5000 (newly changed), progress is 1.0
    // If remainingKm is 0 or less, progress is 0.0
    double progress = (remainingKm / defaultInterval).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Kondisi Oli',
                      style: TextStyle(
                          color: Colors.grey, fontWeight: FontWeight.bold)),
                  if (vehicle.lastServiceDate == null)
                    const Text('Berdasarkan setup awal',
                        style: TextStyle(color: Colors.grey, fontSize: 10)),
                ],
              ),
              Text('${(progress * 100).toInt()}%',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: progress > 0.3 ? Colors.green : Colors.red)),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 12,
              backgroundColor: const Color(0xFFF1F5F9),
              color: progress > 0.3 ? Colors.green : Colors.red,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 14, color: progress > 0.3 ? Colors.blue : Colors.red),
              const SizedBox(width: 6),
              Text(
                  remainingKm > 0
                      ? 'Ganti oli dalam $remainingKm KM lagi'
                      : 'Waktunya ganti oli! (Lewat ${remainingKm.abs()} KM)',
                  style: TextStyle(
                      fontSize: 13,
                      color: progress > 0.3 ? Colors.blue : Colors.red,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMaintenanceList(BuildContext context, List<MaintenanceLog> logs) {
    if (logs.isEmpty) return const Center(child: Text('Belum ada riwayat.'));
    
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: logs.take(5).length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final log = logs[index];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: CircleAvatar(
              backgroundColor: Colors.grey.shade50,
              child: const Icon(Icons.receipt_long_rounded, color: Colors.blue, size: 20),
            ),
            title: Text(log.oilBrand, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            subtitle: Text(DateFormat('dd MMM yyyy').format(log.date), style: const TextStyle(fontSize: 12)),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Rp ${NumberFormat('#,###').format(log.cost)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                Text('${log.odometer} KM', style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickActions(BuildContext context, Vehicle vehicle) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _showOdometerUpdateDialog(context, vehicle),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Color(0xFF0F172A),
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.blue.withOpacity(0.2))),
            ),
            icon: const Icon(Icons.speed_rounded, color: Colors.blue),
            label: const Text('Update KM',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => context.push('/fuel-history'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Color(0xFF0F172A),
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.orange.withOpacity(0.2))),
            ),
            icon: const Icon(Icons.local_gas_station_rounded, color: Colors.orange),
            label: const Text('Isi BBM',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  void _showOdometerUpdateDialog(BuildContext context, Vehicle vehicle) {
    final controller =
        TextEditingController(text: vehicle.lastOdometer.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Odometer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('KM saat ini: ${vehicle.lastOdometer}'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Odometer Baru',
                suffixText: 'KM',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final newKm = int.tryParse(controller.text);
              if (newKm != null && newKm >= vehicle.lastOdometer) {
                await ref
                    .read(vehicleServiceProvider)
                    .updateOdometerOnly(vehicle.id, newKm);
                
                // Smart Reminder Logic
                final kmLeft = vehicle.nextServiceOdometer - newKm;
                if (kmLeft <= 300 && kmLeft > 0) {
                  await NotificationService().scheduleOilChangeReminder(
                    '${vehicle.brand} ${vehicle.model}',
                    kmLeft,
                  );
                } else if (kmLeft <= 0) {
                  await NotificationService().showInstantNotification(
                    '🚨 Ganti Oli SEKARANG!',
                    'Kendaraan ${vehicle.brand} ${vehicle.model} sudah melewati batas service sebesar ${kmLeft.abs()} KM.',
                  );
                }

                if (context.mounted) {
                  ref.invalidate(userVehiclesProvider);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Odometer berhasil diupdate!')));
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('KM baru tidak boleh lebih kecil!')));
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  Widget _buildAIPredictionSection(BuildContext context, Vehicle vehicle) {
    return FutureBuilder<String>(
      future: ref.read(aiServiceProvider).predictNextServiceDate(
        currentKm: vehicle.lastOdometer,
        nextTargetKm: vehicle.nextServiceOdometer,
        avgDailyKm: vehicle.averageDailyKm > 0 ? vehicle.averageDailyKm : 15.0,
      ),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_graph_rounded, color: Colors.blue),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  snapshot.data!,
                  style: const TextStyle(fontSize: 12, color: Colors.blue, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMultiPartTracking(BuildContext context, Vehicle vehicle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Status Komponen', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _partHealthCard('Busi', vehicle.lastSparkPlugKm, 20000, vehicle.lastOdometer, Icons.bolt),
              const SizedBox(width: 12),
              _partHealthCard('Ban', vehicle.lastTireChangeKm, 40000, vehicle.lastOdometer, Icons.tire_repair),
              const SizedBox(width: 12),
              _partHealthCard('Filter Udara', vehicle.lastAirFilterKm, 15000, vehicle.lastOdometer, Icons.air),
              const SizedBox(width: 12),
              _partHealthCard('Aki', 0, 0, 0, Icons.battery_charging_full, isDate: true, date: vehicle.lastBatteryChangeDate),
            ],
          ),
        ),
      ],
    );
  }

  Widget _partHealthCard(String name, int lastKm, int interval, int currentKm, IconData icon, {bool isDate = false, DateTime? date}) {
    double progress = 1.0;
    String label = "OK";
    
    if (isDate) {
      if (date != null) {
        final diff = DateTime.now().difference(date).inDays;
        progress = (1.0 - (diff / 730)).clamp(0.0, 1.0); // 2 years default
        label = "${(progress * 100).toInt()}%";
      } else {
        label = "N/A";
      }
    } else {
      if (interval > 0) {
        int driven = currentKm - lastKm;
        progress = (1.0 - (driven / interval)).clamp(0.0, 1.0);
        label = "${(progress * 100).toInt()}%";
      }
    }

    return Container(
      width: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5)],
      ),
      child: Column(
        children: [
          Icon(icon, color: progress > 0.2 ? Colors.grey : Colors.red, size: 24),
          const SizedBox(height: 8),
          Text(name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: progress > 0.2 ? Colors.blue : Colors.red)),
        ],
      ),
    );
  }

  Widget _buildCommonIssuesSection(BuildContext context, Vehicle vehicle) {
    return FutureBuilder<String>(
      future: ref.read(aiServiceProvider).analyzeCommonIssues(
        brand: vehicle.brand,
        model: vehicle.model,
        currentKm: vehicle.lastOdometer,
      ),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == 'Kendaraan Anda terlihat prima!') return const SizedBox();
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.orange.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800, size: 20),
                  const SizedBox(width: 8),
                  Text('Peringatan Dini AI', style: TextStyle(color: Colors.orange.shade900, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                snapshot.data!,
                style: TextStyle(fontSize: 13, color: Colors.orange.shade900, height: 1.4),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showVehiclePicker(BuildContext context, WidgetRef ref, List<Vehicle> vehicles) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.only(top: 24, bottom: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Pilih Kendaraan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...vehicles.map((v) => ListTile(
              leading: Icon(v.type == VehicleType.car ? Icons.directions_car : Icons.motorcycle),
              title: Text('${v.brand} ${v.model}'),
              onTap: () {
                ref.read(selectedVehicleIdProvider.notifier).select(v.id);
                Navigator.pop(context);
              },
            )),
          ],
        ),
      ),
    );
  }
}

extension on TextStyle {
  get ems => null;
}
