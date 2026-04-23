class FuelLog {
  final String id;
  final String vehicleId;
  final DateTime date;
  final double amountLiters;
  final double totalCost;
  final int odometer;

  FuelLog({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.amountLiters,
    required this.totalCost,
    required this.odometer,
  });

  factory FuelLog.fromJson(Map<String, dynamic> json) {
    return FuelLog(
      id: json['id'],
      vehicleId: json['vehicle_id'],
      date: DateTime.parse(json['date']),
      amountLiters: (json['amount_liters'] as num).toDouble(),
      totalCost: (json['total_cost'] as num).toDouble(),
      odometer: json['odometer'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'vehicle_id': vehicleId,
      'date': date.toIso8601String(),
      'amount_liters': amountLiters,
      'total_cost': totalCost,
      'odometer': odometer,
    };
  }
}
