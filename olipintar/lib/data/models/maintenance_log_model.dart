class MaintenanceLog {
  final String id;
  final String vehicleId;
  final DateTime date;
  final String workshopName;
  final String oilBrand;
  final double volume;
  final double cost;
  final int odometer;
  final String? receiptUrl;
  final String? aiAnalysis;

  MaintenanceLog({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.workshopName,
    required this.oilBrand,
    required this.volume,
    required this.cost,
    required this.odometer,
    this.receiptUrl,
    this.aiAnalysis,
  });

  factory MaintenanceLog.fromJson(Map<String, dynamic> json) {
    return MaintenanceLog(
      id: json['id'],
      vehicleId: json['vehicle_id'],
      date: DateTime.parse(json['date']),
      workshopName: json['workshop_name'],
      oilBrand: json['oil_brand'],
      volume: (json['volume'] as num).toDouble(),
      cost: (json['cost'] as num).toDouble(),
      odometer: json['odometer'],
      receiptUrl: json['receipt_url'],
      aiAnalysis: json['ai_analysis'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'vehicle_id': vehicleId,
      'date': date.toIso8601String(),
      'workshop_name': workshopName,
      'oil_brand': oilBrand,
      'volume': volume,
      'cost': cost,
      'odometer': odometer,
      'receipt_url': receiptUrl,
      'ai_analysis': aiAnalysis,
    };
  }
}
