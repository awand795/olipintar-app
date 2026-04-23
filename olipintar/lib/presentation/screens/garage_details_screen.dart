import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../../data/models/vehicle_model.dart';

class GarageDetailsScreen extends ConsumerWidget {
  const GarageDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicle = ref.watch(currentVehicleProvider);
    if (vehicle == null) return const Scaffold(body: Center(child: Text('Pilih kendaraan')));

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Garasi Digital', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildVehicleHeader(vehicle),
            const SizedBox(height: 32),
            const Text('Dokumen Kendaraan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildDocCard('STNK (Surat Tanda Nomor Kendaraan)', vehicle.stnkUrl, Icons.badge_rounded, Colors.blue),
            const SizedBox(height: 16),
            _buildDocCard('Polis Asuransi', vehicle.insuranceUrl, Icons.security_rounded, Colors.green),
            const SizedBox(height: 32),
            const Text('Spesifikasi Teknis', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildSpecTile('Kapasitas Oli', '${vehicle.oilCapacity} L'),
            _buildSpecTile('Tipe Busi', vehicle.sparkPlugType ?? '-'),
            _buildSpecTile('Ban Depan', vehicle.tireSizeFront ?? '-'),
            _buildSpecTile('Ban Belakang', vehicle.tireSizeRear ?? '-'),
            _buildSpecTile('Oli Rekomendasi', vehicle.recommendedOil ?? '-'),
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleHeader(Vehicle v) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Icon(v.type == VehicleType.car ? Icons.directions_car : Icons.motorcycle, color: Colors.white, size: 48),
          const SizedBox(height: 16),
          Text('${v.brand} ${v.model}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          Text(v.plateNumber, style: const TextStyle(color: Colors.white70, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildDocCard(String title, String? url, IconData icon, Color color) {
    bool hasDoc = url != null && url.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                Text(hasDoc ? 'Dokumen Tersedia' : 'Belum diunggah', 
                     style: TextStyle(color: hasDoc ? Colors.green : Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          if (hasDoc)
            IconButton(onPressed: () {}, icon: const Icon(Icons.visibility_rounded, color: Colors.blue))
          else
            IconButton(onPressed: () {}, icon: const Icon(Icons.add_a_photo_rounded, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildSpecTile(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
