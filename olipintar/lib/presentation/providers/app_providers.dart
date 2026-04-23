import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/vehicle_service.dart';
import '../../data/services/maintenance_service.dart';
import '../../data/services/fuel_service.dart';
import '../../data/services/ai_service.dart';
import '../../data/models/vehicle_model.dart';

final authServiceProvider = Provider((ref) => AuthService());
final vehicleServiceProvider = Provider((ref) => VehicleService());
final maintenanceServiceProvider = Provider((ref) => MaintenanceService());
final fuelServiceProvider = Provider((ref) => FuelService());
final aiServiceProvider = Provider((ref) => AIService());

// Dark Mode Provider using Notifier (Riverpod 3.x way)
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;
  
  void setThemeMode(ThemeMode mode) => state = mode;
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

// Multi-Vehicle Support
final userVehiclesProvider = FutureProvider<List<Vehicle>>((ref) async {
  final auth = ref.watch(authServiceProvider);
  final user = auth.currentUser;
  if (user == null) return [];
  
  final response = await Supabase.instance.client
      .from('vehicles')
      .select()
      .eq('user_id', user.id);
  
  return (response as List).map((e) => Vehicle.fromJson(e)).toList();
});

class SelectedVehicleIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  
  void select(String? id) => state = id;
}

final selectedVehicleIdProvider = NotifierProvider<SelectedVehicleIdNotifier, String?>(SelectedVehicleIdNotifier.new);

final currentVehicleProvider = Provider<Vehicle?>((ref) {
  final vehicles = ref.watch(userVehiclesProvider).value ?? [];
  final selectedId = ref.watch(selectedVehicleIdProvider);
  
  if (vehicles.isEmpty) return null;
  if (selectedId == null) return vehicles.first;
  
  return vehicles.firstWhere((v) => v.id == selectedId, orElse: () => vehicles.first);
});

final maintenanceLogsProvider = FutureProvider.family((ref, String vehicleId) async {
  return ref.watch(maintenanceServiceProvider).getLogsByVehicleId(vehicleId);
});
