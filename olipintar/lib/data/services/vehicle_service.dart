import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/vehicle_model.dart';

class VehicleService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<Vehicle?> getVehicleByUserId(String userId) async {
    final response = await _supabase
        .from('vehicles')
        .select()
        .eq('user_id', userId)
        .maybeSingle();

    if (response == null) return null;
    return Vehicle.fromJson(response);
  }

  Future<Vehicle> createVehicle(Vehicle vehicle) async {
    final response = await _supabase
        .from('vehicles')
        .insert(vehicle.toJson())
        .select()
        .single();
    return Vehicle.fromJson(response);
  }

  Future<void> updateOdometerOnly(String vehicleId, int newOdometer) async {
    await _supabase
        .from('vehicles')
        .update({'last_odometer': newOdometer})
        .eq('id', vehicleId);
  }

  Future<void> updateAverageDailyKm(String vehicleId, double avgKm) async {
    await _supabase
        .from('vehicles')
        .update({'average_daily_km': avgKm})
        .eq('id', vehicleId);
  }
}
