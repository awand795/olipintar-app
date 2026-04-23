enum VehicleType { car, motorcycle }

class Vehicle {
  final String id;
  final String userId;
  final String plateNumber;
  final VehicleType type;
  final String brand;
  final String model;
  final int lastOdometer;
  final int nextServiceOdometer;
  final DateTime? lastServiceDate;
  
  // Detailed Garage Fields
  final double oilCapacity;
  final String? sparkPlugType;
  final String? tireSizeFront;
  final String? tireSizeRear;
  final String? recommendedOil;
  final String? stnkUrl;
  final String? insuranceUrl;
  
  // Advanced Tracking
  final int lastSparkPlugKm;
  final int lastTireChangeKm;
  final DateTime? lastBatteryChangeDate;
  final int lastAirFilterKm;
  final double averageDailyKm;

  Vehicle({
    required this.id,
    required this.userId,
    required this.plateNumber,
    required this.type,
    required this.brand,
    required this.model,
    required this.lastOdometer,
    required this.nextServiceOdometer,
    this.lastServiceDate,
    this.oilCapacity = 0.0,
    this.sparkPlugType,
    this.tireSizeFront,
    this.tireSizeRear,
    this.recommendedOil,
    this.stnkUrl,
    this.insuranceUrl,
    this.lastSparkPlugKm = 0,
    this.lastTireChangeKm = 0,
    this.lastBatteryChangeDate,
    this.lastAirFilterKm = 0,
    this.averageDailyKm = 0.0,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id'],
      userId: json['user_id'],
      plateNumber: json['plate_number'],
      type: json['type'] == 'car' ? VehicleType.car : VehicleType.motorcycle,
      brand: json['brand'],
      model: json['model'],
      lastOdometer: json['last_odometer'] ?? 0,
      nextServiceOdometer: json['next_service_odometer'] ?? 0,
      lastServiceDate: json['last_service_date'] != null 
          ? DateTime.parse(json['last_service_date']) 
          : null,
      oilCapacity: (json['oil_capacity'] as num?)?.toDouble() ?? 0.0,
      sparkPlugType: json['spark_plug_type'],
      tireSizeFront: json['tire_size_front'],
      tireSizeRear: json['tire_size_rear'],
      recommendedOil: json['recommended_oil'],
      stnkUrl: json['stnk_url'],
      insuranceUrl: json['insurance_url'],
      lastSparkPlugKm: json['last_spark_plug_km'] ?? 0,
      lastTireChangeKm: json['last_tire_change_km'] ?? 0,
      lastBatteryChangeDate: json['last_battery_change_date'] != null
          ? DateTime.parse(json['last_battery_change_date'])
          : null,
      lastAirFilterKm: json['last_air_filter_km'] ?? 0,
      averageDailyKm: (json['average_daily_km'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'plate_number': plateNumber,
      'type': type == VehicleType.car ? 'car' : 'motorcycle',
      'brand': brand,
      'model': model,
      'last_odometer': lastOdometer,
      'next_service_odometer': nextServiceOdometer,
      'last_service_date': lastServiceDate?.toIso8601String(),
      'oil_capacity': oilCapacity,
      'spark_plug_type': sparkPlugType,
      'tire_size_front': tireSizeFront,
      'tire_size_rear': tireSizeRear,
      'recommended_oil': recommendedOil,
      'stnk_url': stnkUrl,
      'insurance_url': insuranceUrl,
      'last_spark_plug_km': lastSparkPlugKm,
      'last_tire_change_km': lastTireChangeKm,
      'last_battery_change_date': lastBatteryChangeDate?.toIso8601String(),
      'last_air_filter_km': lastAirFilterKm,
      'average_daily_km': averageDailyKm,
    };
  }
}
