import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  Future<void> _makeCall(String number) async {
    final Uri url = Uri.parse('tel:$number');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Bantuan Darurat', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.redAccent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _buildEmergencyCard(
              'Panggilan Darurat Umum',
              '112',
              Icons.phone_in_talk_rounded,
              Colors.red,
            ),
            const SizedBox(height: 16),
            _buildEmergencyCard(
              'Derek Mobil (Jasa Marga)',
              '14080',
              Icons.car_repair_rounded,
              Colors.blue,
            ),
            const SizedBox(height: 16),
            _buildEmergencyCard(
              'Polisi',
              '110',
              Icons.local_police_rounded,
              Colors.indigo,
            ),
            const SizedBox(height: 32),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Bengkel Terdekat (Simulasi)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 16),
            _buildWorkshopTile('Bengkel Maju Jaya', '2.5 KM', '08123456789'),
            _buildWorkshopTile('Planet Ban Terdekat', '1.2 KM', '08112233445'),
            _buildWorkshopTile('Astra Shell Helix', '4.0 KM', '08998877665'),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyCard(String title, String number, IconData icon, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 10)],
      ),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: color.withOpacity(0.1), radius: 28, child: Icon(icon, color: color, size: 30)),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(number, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 20)),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _makeCall(number),
            icon: const Icon(Icons.call_rounded, color: Colors.green, size: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkshopTile(String name, String distance, String phone) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: const Icon(Icons.location_on_rounded, color: Colors.red),
        title: Text(name),
        subtitle: Text(distance),
        trailing: IconButton(icon: const Icon(Icons.call, color: Colors.blue), onPressed: () => _makeCall(phone)),
      ),
    );
  }
}
