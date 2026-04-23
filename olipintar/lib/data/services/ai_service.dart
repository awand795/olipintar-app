import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/constants.dart';
import 'ai_queue_service.dart';

class AIService {
  final String _apiUrl = AppConstants.aiApiUrl;
  final String _apiKey = AppConstants.aiApiKey;
  final AIQueueService _queue = AIQueueService();

  String _cleanText(String text) {
    return text.split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .join(' ')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  Future<Map<String, dynamic>> extractDataFromRawText(String rawText) async {
    final cleanedText = _cleanText(rawText);
    
    return _queue.enqueue(() async {
      final prompt = """
Tugas: Ekstrak data dari teks struk berikut ke format JSON.
Teks: [$cleanedText]
Data yang dibutuhkan: Tanggal transaksi, Nama Bengkel, Merk Oli, Volume (L), Total biaya, Odometer.
Penting: Berikan HANYA output JSON saja, tanpa penjelasan apapun.
""";

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'message': prompt,
          'model': 'apifreellm', // Menggunakan model default sesuai dokumen
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final content = data['response'];
          String jsonStr = content.replaceAll('```json', '').replaceAll('```', '').trim();
          return jsonDecode(jsonStr);
        }
        throw Exception('API Response Error');
      } else if (response.statusCode == 429) {
        throw Exception('Rate Limit: Tunggu 40 detik.');
      } else {
        throw Exception('Gagal memproses data: ${response.statusCode}');
      }
    });
  }

  Future<String> analyzeOilHealth({
    required String vehicleInfo,
    required String lastChangeDate,
    required int lastOdometer,
    required String oilType,
    required String currentDate,
    required int currentOdometer,
    required int nextServiceOdometer,
  }) async {
    return _queue.enqueue(() async {
      final prompt = """
KONTEKS:
Anda adalah 'Mekanik Pintar', asisten ahli perawatan kendaraan. 
Pengguna BARU SAJA SELESAI melakukan ganti oli hari ini. OLI MASIH SANGAT BARU (100% FRESH).

DATA KENDARAAN: $vehicleInfo
- Tanggal Ganti Oli: $lastChangeDate
- Odometer Saat Ganti (Sekarang): $currentOdometer KM
- Jenis Oli Yang Baru Dipakai: $oilType
- Target Ganti Berikutnya: $nextServiceOdometer KM

TUGAS ANDA:
1. Berikan apresiasi karena pengguna sudah disiplin mengganti oli.
2. Jelaskan secara singkat bahwa oli $oilType ini sekarang dalam kondisi prima.
3. Ingatkan pengguna untuk kembali melakukan pengecekan atau penggantian saat mendekati $nextServiceOdometer KM.
4. JANGAN menyarankan ganti oli sekarang, karena olinya baru saja diganti di KM ini.

Gaya bahasa: Ramah, profesional, singkat, dan padat (maksimal 3-4 kalimat). Gunakan Markdown untuk penekanan.
""";

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'message': prompt,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['response'] ?? 'Gagal mendapatkan analisis.';
      } else {
        throw Exception('Rate Limit atau Error AI');
      }
    });
  }

  Future<String> analyzeFuelEfficiency({
    required String vehicleInfo,
    required double liters,
    required double cost,
    required int currentOdometer,
    required double kmPerLiter,
  }) async {
    return _queue.enqueue(() async {
      final prompt = """
KONTEKS:
Anda adalah 'Mekanik Pintar'. Pengguna baru saja mengisi bensin.

DATA:
- Kendaraan: $vehicleInfo
- Jumlah: $liters Liter
- Biaya: Rp $cost
- Odometer: $currentOdometer KM
- Efisiensi: $kmPerLiter KM/Liter (dari pengisian sebelumnya jika ada)

TUGAS:
Berikan komentar singkat tentang efisiensi bensin ini. 
Jika efisiensinya bagus (misal > 12 km/l untuk mobil), beri pujian. 
Jika boros, beri tips ringan (seperti cek tekanan ban atau filter udara).
Jawab dalam 2-3 kalimat santai.
""";

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({'message': prompt}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['response'] ?? 'Gagal mendapatkan analisis.';
      }
      return 'AI sedang istirahat.';
    });
  }

  Future<String> predictNextServiceDate({
    required int currentKm,
    required int nextTargetKm,
    required double avgDailyKm,
  }) async {
    return _queue.enqueue(() async {
      final prompt = """
KONTEKS:
Anda adalah asisten peramal servis kendaraan.

DATA:
- KM Sekarang: $currentKm
- Target Servis Berikutnya: $nextTargetKm KM
- Rata-rata Pemakaian Harian: $avgDailyKm KM/hari

TUGAS:
1. Hitung sisa jarak ($nextTargetKm - $currentKm).
2. Jika avgDailyKm > 0, hitung berapa hari lagi sisa jarak itu akan tercapai.
3. Berikan prediksi tanggal (hitung dari hari ini) kapan pengguna harus ganti oli.
4. Jawab dengan gaya santai: "Berdasarkan pemakaian harianmu ($avgDailyKm KM), kamu diprediksi akan ganti oli lagi pada [Tanggal]. Siapkan budget sekitar Rp 150rb - 300rb ya!"
""";

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({'message': prompt}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['response'] ?? 'Gagal memprediksi.';
      }
      return 'Gagal memprediksi tanggal.';
    });
  }

  Future<String> analyzeCommonIssues({
    required String brand,
    required String model,
    required int currentKm,
  }) async {
    return _queue.enqueue(() async {
      final prompt = """
KONTEKS:
Anda adalah pakar mekanik 'Mekanik Pintar'.

DATA:
- Kendaraan: $brand $model
- Odometer: $currentKm KM

TUGAS:
1. Berikan 1 peringatan dini tentang masalah umum yang sering terjadi pada model $brand $model saat mencapai sekitar $currentKm KM (atau kelipatannya).
2. Berikan saran pencegahan singkat.
3. Gunakan gaya bahasa asisten ahli yang peduli.
""";

      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({'message': prompt}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['response'] ?? 'Kendaraan Anda terlihat prima!';
      }
      return 'Gagal menganalisis isu.';
    });
  }
}
