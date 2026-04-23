import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/app_providers.dart';
import '../../data/models/fuel_log_model.dart';
import '../../data/models/vehicle_model.dart';

class FuelHistoryScreen extends ConsumerWidget {
  const FuelHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicle = ref.watch(currentVehicleProvider);
    if (vehicle == null) return const Scaffold(body: Center(child: Text('Pilih kendaraan dulu')));

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Konsumsi BBM', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
      ),
      body: _buildBody(context, ref, vehicle),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddFuelDialog(context, ref, vehicle),
        label: const Text('Isi Bensin'),
        icon: const Icon(Icons.local_gas_station_rounded),
        backgroundColor: Colors.orange,
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, Vehicle vehicle) {
    // We would normally have a provider for fuel logs
    return FutureBuilder<List<FuelLog>>(
      future: ref.read(fuelServiceProvider).getFuelLogsByVehicleId(vehicle.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.isEmpty) return const Center(child: Text('Belum ada riwayat BBM.'));

        final logs = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: logs.length,
          itemBuilder: (context, index) {
            final log = logs[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: Colors.orange.withOpacity(0.1), child: const Icon(Icons.local_gas_station, color: Colors.orange)),
                title: Text('${log.amountLiters} Liter - Rp ${NumberFormat('#,###').format(log.totalCost)}'),
                subtitle: Text('${DateFormat('dd MMM yyyy').format(log.date)} • ${log.odometer} KM'),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddFuelDialog(BuildContext context, WidgetRef ref, Vehicle vehicle) {
    final literController = TextEditingController();
    final costController = TextEditingController();
    final odoController = TextEditingController(text: vehicle.lastOdometer.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Input Pengisian BBM'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: literController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Jumlah Liter')),
            TextField(controller: costController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Biaya (Rp)')),
            TextField(controller: odoController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Odometer Saat Ini')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final liters = double.tryParse(literController.text) ?? 0;
              final cost = double.tryParse(costController.text) ?? 0;
              final odo = int.tryParse(odoController.text) ?? 0;

              if (liters > 0 && cost > 0 && odo >= vehicle.lastOdometer) {
                final log = FuelLog(
                  id: '',
                  vehicleId: vehicle.id,
                  date: DateTime.now(),
                  amountLiters: liters,
                  totalCost: cost,
                  odometer: odo,
                );
                
                await ref.read(fuelServiceProvider).addFuelLog(log);
                
                // Get analysis
                final analysis = await ref.read(aiServiceProvider).analyzeFuelEfficiency(
                  vehicleInfo: '${vehicle.brand} ${vehicle.model}',
                  liters: liters,
                  cost: cost,
                  currentOdometer: odo,
                  kmPerLiter: 0, // Simplified for now
                );

                if (context.mounted) {
                  Navigator.pop(context);
                  _showAIAnalysisDialog(context, analysis);
                  ref.invalidate(userVehiclesProvider);
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showAIAnalysisDialog(BuildContext context, String analysis) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Analisis Mekanik Pintar'),
        content: Text(analysis),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Oke'))],
      ),
    );
  }
}
