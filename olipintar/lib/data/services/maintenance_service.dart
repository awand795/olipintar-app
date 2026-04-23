import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/maintenance_log_model.dart';

class MaintenanceService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<MaintenanceLog>> getLogsByVehicleId(String vehicleId) async {
    final response = await _supabase
        .from('maintenance_logs')
        .select()
        .eq('vehicle_id', vehicleId)
        .order('date', ascending: false);

    return (response as List).map((e) => MaintenanceLog.fromJson(e)).toList();
  }

  Future<MaintenanceLog> addLog(MaintenanceLog log) async {
    final response = await _supabase
        .from('maintenance_logs')
        .insert(log.toJson())
        .select()
        .single();

    // Also update vehicle last service info
    await _supabase
        .from('vehicles')
        .update({
          'last_odometer': log.odometer,
          'last_service_date': log.date.toIso8601String(),
          'next_service_odometer': log.odometer + 5000,
        })
        .eq('id', log.vehicleId);

    return MaintenanceLog.fromJson(response);
  }

  Future<void> updateLogAnalysis(String logId, String analysis) async {
    await _supabase
        .from('maintenance_logs')
        .update({'ai_analysis': analysis})
        .eq('id', logId);
  }
}
