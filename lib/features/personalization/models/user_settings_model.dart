class UserSettingsModel {
  final String userSettingsId;
  final String userId;
  String priceCategory;
  bool canBypassPayment;
  bool canOrderWithoutStock; 
  double creditLimit;
  double usedCredit;
  double customDiscountRate;
  double? minimumOrderAmount;
  String? adminNotes;
  bool isActive;
  DateTime? createdAt;
  DateTime? updatedAt;

  UserSettingsModel({
    required this.userSettingsId,
    required this.userId,
    this.priceCategory = 'A',
    this.canBypassPayment = false,
    this.canOrderWithoutStock = false, 
    this.creditLimit = 0,
    this.usedCredit = 0,
    this.customDiscountRate = 0,
    this.minimumOrderAmount,
    this.adminNotes,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  /// Helper methods
  double get availableCredit => creditLimit - usedCredit;

  bool get hasCredit => availableCredit > 0;

  /// Static function to create an empty user settings model
  static UserSettingsModel empty() => UserSettingsModel(
        userSettingsId: '',
        userId: '',
      );

  /// Convert model to JSON structure for API
  Map<String, dynamic> toJson() {
    return {
      'userSettingsId': userSettingsId,
      'userId': userId,
      'priceCategory': priceCategory,
      'canBypassPayment': canBypassPayment,
      'canOrderWithoutStock': canOrderWithoutStock, 
      'creditLimit': creditLimit,
      'usedCredit': usedCredit,
      'customDiscountRate': customDiscountRate,
      'minimumOrderAmount': minimumOrderAmount,
      'adminNotes': adminNotes,
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  /// Factory method to create UserSettingsModel from JSON
  factory UserSettingsModel.fromJson(Map<String, dynamic> data) {
    return UserSettingsModel(
      userSettingsId: data['UserSettingsId'] ?? data['userSettingsId'] ?? '',
      userId: data['UserId'] ?? data['userId'] ?? '',
      priceCategory: data['PriceCategory'] ?? data['priceCategory'] ?? 'A',
      canBypassPayment: data['CanBypassPayment'] ?? data['canBypassPayment'] ?? false,
      canOrderWithoutStock: data['CanOrderWithoutStock'] ?? data['canOrderWithoutStock'] ?? false, 
      creditLimit: _parseDouble(data['CreditLimit'] ?? data['creditLimit']) ?? 0,
      usedCredit: _parseDouble(data['UsedCredit'] ?? data['usedCredit']) ?? 0,
      customDiscountRate: _parseDouble(data['CustomDiscountRate'] ?? data['customDiscountRate']) ?? 0,
      minimumOrderAmount: _parseDouble(data['MinimumOrderAmount'] ?? data['minimumOrderAmount']),
      adminNotes: data['AdminNotes'] ?? data['adminNotes'],
      isActive: data['IsActive'] ?? data['isActive'] ?? true,
      createdAt: _parseDateTime(data['CreatedAt'] ?? data['createdAt']),
      updatedAt: _parseDateTime(data['UpdatedAt'] ?? data['updatedAt']),
    );
  }

  /// Parse double from various types
  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      try {
        return double.parse(value);
      } catch (e) {
        print('Failed to parse double from string: $value');
        return null;
      }
    }
    return null;
  }

  /// Parse DateTime from various types
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;

    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        print('Failed to parse date string: $value');
        return null;
      }
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }

  /// Create a copy with updated fields
  UserSettingsModel copyWith({
    String? userSettingsId,
    String? userId,
    String? priceCategory,
    bool? canBypassPayment,
    bool? canOrderWithoutStock, 
    double? creditLimit,
    double? usedCredit,
    double? customDiscountRate,
    double? minimumOrderAmount,
    String? adminNotes,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserSettingsModel(
      userSettingsId: userSettingsId ?? this.userSettingsId,
      userId: userId ?? this.userId,
      priceCategory: priceCategory ?? this.priceCategory,
      canBypassPayment: canBypassPayment ?? this.canBypassPayment,
      canOrderWithoutStock: canOrderWithoutStock ?? this.canOrderWithoutStock, 
      creditLimit: creditLimit ?? this.creditLimit,
      usedCredit: usedCredit ?? this.usedCredit,
      customDiscountRate: customDiscountRate ?? this.customDiscountRate,
      minimumOrderAmount: minimumOrderAmount ?? this.minimumOrderAmount,
      adminNotes: adminNotes ?? this.adminNotes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// ⚠️ **`priceCategory` bilerek gönderilmiyor (Faz 10).** Müşterinin fiyat
  /// listesi artık **şirket başına** atanıyor
  /// (`PUT /api/users/{id}/price-categories`); eski tek değerli
  /// `user_settings.priceCategory` kolonunun sahibi panel değil. Gövdeye
  /// konsaydı API onu **varsayılan şirkete göre** doğrulardı ve o şirkette
  /// karşılığı olmayan eski bir değer, kredi limiti gibi ilgisiz bir alanı
  /// kaydetmeyi 400 ile düşürürdü.
  ///
  /// 🔴 **Altı alan daha çıktı.** `PUT /api/usersettings/{id}` gövdesinde
  /// görürse isteğin **tamamını 400** ile reddediyor:
  ///  * `canBypassPayment` / `creditLimit` / `usedCredit` — Faz 28'de şirket
  ///    başına indi (`PUT /api/users/{id}/credit-limits`).
  ///  * `canOrderWithoutStock` / `customDiscountRate` / `minimumOrderAmount` —
  ///    şirket başına indi (`PUT /api/users/{id}/company-settings`).
  ///
  /// Geriye bu uçtan yazılabilen iki alan kaldı.
  UserSettingsUpdateDto toUpdateDto() {
    return UserSettingsUpdateDto(
      adminNotes: adminNotes,
      isActive: isActive,
    );
  }
}

/// DTO for creating user settings
class UserSettingsCreateDto {
  final String userId;
  final String priceCategory;
  final bool canBypassPayment;
  final bool canOrderWithoutStock; 
  final double creditLimit;
  final double customDiscountRate;
  final double? minimumOrderAmount;
  final String? adminNotes;

  UserSettingsCreateDto({
    required this.userId,
    this.priceCategory = 'A',
    this.canBypassPayment = false,
    this.canOrderWithoutStock = false, 
    this.creditLimit = 0,
    this.customDiscountRate = 0,
    this.minimumOrderAmount,
    this.adminNotes,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'priceCategory': priceCategory,
      'canBypassPayment': canBypassPayment,
      'canOrderWithoutStock': canOrderWithoutStock, 
      'creditLimit': creditLimit,
      'customDiscountRate': customDiscountRate,
      'minimumOrderAmount': minimumOrderAmount,
      'adminNotes': adminNotes,
    };
  }
}

/// DTO for updating user settings
class UserSettingsUpdateDto {
  final String? priceCategory;
  final bool? canBypassPayment;
  final bool? canOrderWithoutStock;
  final double? creditLimit;
  final double? usedCredit;        // ← YENİ
  final double? customDiscountRate;
  final double? minimumOrderAmount;
  final String? adminNotes;
  final bool? isActive;

  UserSettingsUpdateDto({
    this.priceCategory,
    this.canBypassPayment,
    this.canOrderWithoutStock,
    this.creditLimit,
    this.usedCredit,               // ← YENİ
    this.customDiscountRate,
    this.minimumOrderAmount,
    this.adminNotes,
    this.isActive,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};

    if (priceCategory != null)      data['priceCategory']      = priceCategory;
    if (canBypassPayment != null)   data['canBypassPayment']   = canBypassPayment;
    if (canOrderWithoutStock != null) data['canOrderWithoutStock'] = canOrderWithoutStock;
    if (creditLimit != null)        data['creditLimit']        = creditLimit;
    if (usedCredit != null)         data['usedCredit']         = usedCredit;  // ← YENİ
    if (customDiscountRate != null) data['customDiscountRate'] = customDiscountRate;
    if (minimumOrderAmount != null) data['minimumOrderAmount'] = minimumOrderAmount;
    if (adminNotes != null)         data['adminNotes']         = adminNotes;
    if (isActive != null)           data['isActive']           = isActive;

    return data;
  }
}

/// Price category info model
class PriceCategoryInfo {
  final String category;
  final String displayName;
  final String description;
  final int markupPercentage;

  PriceCategoryInfo({
    required this.category,
    required this.displayName,
    required this.description,
    required this.markupPercentage,
  });

  factory PriceCategoryInfo.fromJson(Map<String, dynamic> json) {
    return PriceCategoryInfo(
      category: json['Category'] ?? json['category'] ?? '',
      displayName: json['DisplayName'] ?? json['displayName'] ?? '',
      description: json['Description'] ?? json['description'] ?? '',
      markupPercentage: _parseMarkupPercentage(json['MarkupPercentage'] ?? json['markupPercentage']),
    );
  }

  static int _parseMarkupPercentage(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      try {
        return int.parse(value);
      } catch (e) {
        return 0;
      }
    }
    return 0;
  }

  Map<String, dynamic> toJson() {
    return {
      'Category': category,
      'DisplayName': displayName,
      'Description': description,
      'MarkupPercentage': markupPercentage,
    };
  }
}