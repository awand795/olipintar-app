import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/fuel_log_model.dart';

class FuelService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<FuelLog>> getFuelLogsByVehicleId(String vehicleId) async {
    final response = await _supabase
        .from('fuel_logs')
        .select()
        .eq('vehicle_id', vehicleId)
        .order('date', ascending: false);

    return (response as List).map((e) => FuelLog.fromJson(e)).toList();
  }

  Future<FuelLog> addFuelLog(FuelLog log) async {
    final response = await _supabase
        .from('fuel_logs')
        .insert(log.toJson())
        .select()
        .single();
    
    // Update vehicle odometer as well
    await _supabase
        .from('vehicles')
        .update({'last_odometer': log.odometer})
        .eq('id', log.vehicleId);

    return FuelLog.fromJson(response);
  }
}
