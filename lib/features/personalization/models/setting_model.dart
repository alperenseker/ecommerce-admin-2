class SettingsModel {
  final String? id;
  double taxRate;
  double shippingCost;
  double? freeShippingThreshold;
  String appName;
  String appLogo;

  // Point-based system variables
  double pointsPerPurchase;   // Points earned per dollar spent
  double pointsPerReview;
  double pointsPerRating;
  double pointsToDollarConversion; // How many points equal $1
  bool isTaxShippingEnabled;
  bool isPointBaseEnabled;

  /// Constructor for SettingModel.
  SettingsModel({
    this.id,
    this.taxRate = 0.0,
    this.shippingCost = 0.0,
    this.freeShippingThreshold,
    this.appName = '',
    this.appLogo = '',
    this.pointsPerPurchase = 0.0,
    this.pointsPerReview = 0.0,
    this.pointsPerRating = 0.0,
    this.pointsToDollarConversion = 100.0,  // Default: 100 points = $1
    this.isTaxShippingEnabled = true,
    this.isPointBaseEnabled = true,
  });

  /// Convert model to JSON structure for storing data in Firebase.
  Map<String, dynamic> toJson() {
    return {
      'taxRate': taxRate,
      'shippingCost': shippingCost,
      'freeShippingThreshold': freeShippingThreshold,
      'appName': appName,
      'appLogo': appLogo,
      'pointsPerPurchase': pointsPerPurchase,
      'pointsPerReview': pointsPerReview,
      'pointsPerRating': pointsPerRating,
      'pointsToDollarConversion': pointsToDollarConversion,  // New variable
      'isTaxShippingEnabled': isTaxShippingEnabled,
      'isPointBaseEnabled': isPointBaseEnabled,

    };
  }

  /// Factory method to create a SettingModel from a Firebase document snapshot.
  factory SettingsModel.fromJson(Map<String, dynamic> json) {
    return SettingsModel(
      id: json['id']?.toString(),
      taxRate: (json['taxRate'] as num?)?.toDouble() ?? 0.0,
      shippingCost: (json['shippingCost'] as num?)?.toDouble() ?? 0.0,
      freeShippingThreshold: (json['freeShippingThreshold'] as num?)?.toDouble(),
      appName: json['appName'] ?? '',
      appLogo: json['appLogo'] ?? '',
      pointsPerPurchase: (json['pointsPerPurchase'] as num?)?.toDouble() ?? 0.0,
      pointsPerReview: (json['pointsPerReview'] as num?)?.toDouble() ?? 0.0,
      pointsPerRating: (json['pointsPerRating'] as num?)?.toDouble() ?? 0.0,
      pointsToDollarConversion: (json['pointsToDollarConversion'] as num?)?.toDouble() ?? 100.0,
      isTaxShippingEnabled: json['isTaxShippingEnabled'] ?? false,
      isPointBaseEnabled: json['isPointBaseEnabled'] ?? false,
    );
  }
}

