import 'package:t_utils/utils/formatters/formatter.dart';

class AddressModel {
  final String id;
  final String userId;
  final String addressType;
  final String title;
  final String firstName;
  final String lastName;
  final String phone;
  final String email;
  final String country;
  final String city;
  final String district;
  final String neighborhood;
  final String addressLine1;
  final String addressLine2;
  final String postalCode;
  final bool isDefault;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  AddressModel({
    required this.id,
    required this.userId,
    required this.addressType,
    required this.title,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.email,
    required this.country,
    required this.city,
    required this.district,
    required this.neighborhood,
    required this.addressLine1,
    required this.addressLine2,
    required this.postalCode,
    required this.isDefault,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  /// Full name helper
  String get fullName => '$firstName $lastName';
  String get formattedPhoneNo => TFormatter.formatPhoneNumber(phone);

  /// Empty model
  static AddressModel empty() => AddressModel(
        id: '',
        userId: '',
        addressType: '',
        title: '',
        firstName: '',
        lastName: '',
        phone: '',
        email: '',
        country: '',
        city: '',
        district: '',
        neighborhood: '',
        addressLine1: '',
        addressLine2: '',
        postalCode: '',
        isDefault: false,
        isActive: true,
      );

  /// To JSON (Backend/API uyumlu)
  Map<String, dynamic> toJson() {
    return {
      'addressId': id,
      'userId': userId,
      'addressType': addressType,
      'title': title,
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'email': email,
      'country': country,
      'city': city,
      'district': district,
      'neighborhood': neighborhood,
      'addressLine1': addressLine1,
      'addressLine2': addressLine2,
      'postalCode': postalCode,
      'isDefault': isDefault,
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  /// From JSON - Backend'den gelen data için (tek parametre)
  /// FIXED: PascalCase ve camelCase her ikisini de destekler
  factory AddressModel.fromJson(Map<String, dynamic> data) {
    return AddressModel(
      // Backend hem addressId hem addressid hem AddressId gönderebilir, hepsini destekle
      id: data['addressId'] ?? data['addressid'] ?? data['AddressId'] ?? data['id'] ?? '',
      userId: data['userId'] ?? data['userid'] ?? data['UserId'] ?? '',
      addressType: data['addressType'] ?? data['addresstype'] ?? data['AddressType'] ?? '',
      title: data['title'] ?? data['Title'] ?? '',
      firstName: data['firstName'] ?? data['firstname'] ?? data['FirstName'] ?? '',
      lastName: data['lastName'] ?? data['lastname'] ?? data['LastName'] ?? '',
      phone: data['phone'] ?? data['Phone'] ?? '',
      email: data['email'] ?? data['Email'] ?? '',
      country: data['country'] ?? data['Country'] ?? '',
      city: data['city'] ?? data['City'] ?? '',
      district: data['district'] ?? data['District'] ?? '',
      neighborhood: data['neighborhood'] ?? data['Neighborhood'] ?? '',
      addressLine1: data['addressLine1'] ?? data['addressline1'] ?? data['AddressLine1'] ?? '',
      addressLine2: data['addressLine2'] ?? data['addressline2'] ?? data['AddressLine2'] ?? '',
      postalCode: data['postalCode'] ?? data['postalcode'] ?? data['PostalCode'] ?? '',
      isDefault: data['isDefault'] ?? data['isdefault'] ?? data['IsDefault'] ?? false,
      isActive: data['isActive'] ?? data['isactive'] ?? data['IsActive'] ?? true,
      createdAt: data['createdAt'] != null 
          ? _parseDateTime(data['createdAt'])
          : data['createdat'] != null
              ? _parseDateTime(data['createdat'])
              : data['CreatedAt'] != null
                  ? _parseDateTime(data['CreatedAt'])
                  : null,
      updatedAt: data['updatedAt'] != null
          ? _parseDateTime(data['updatedAt'])
          : data['updatedat'] != null
              ? _parseDateTime(data['updatedat'])
              : data['UpdatedAt'] != null
                  ? _parseDateTime(data['UpdatedAt'])
                  : null,
    );
  }

  /// From JSON with ID - Eski Firebase/Firestore uyumluluğu için
  factory AddressModel.fromJsonWithId(String id, Map<String, dynamic> data) {
    return AddressModel(
      id: id,
      userId: data['userId'] ?? data['userid'] ?? data['UserId'] ?? '',
      addressType: data['addressType'] ?? data['addresstype'] ?? data['AddressType'] ?? '',
      title: data['title'] ?? data['Title'] ?? '',
      firstName: data['firstName'] ?? data['firstname'] ?? data['FirstName'] ?? '',
      lastName: data['lastName'] ?? data['lastname'] ?? data['LastName'] ?? '',
      phone: data['phone'] ?? data['Phone'] ?? '',
      email: data['email'] ?? data['Email'] ?? '',
      country: data['country'] ?? data['Country'] ?? '',
      city: data['city'] ?? data['City'] ?? '',
      district: data['district'] ?? data['District'] ?? '',
      neighborhood: data['neighborhood'] ?? data['Neighborhood'] ?? '',
      addressLine1: data['addressLine1'] ?? data['addressline1'] ?? data['AddressLine1'] ?? '',
      addressLine2: data['addressLine2'] ?? data['addressline2'] ?? data['AddressLine2'] ?? '',
      postalCode: data['postalCode'] ?? data['postalcode'] ?? data['PostalCode'] ?? '',
      isDefault: data['isDefault'] ?? data['isdefault'] ?? data['IsDefault'] ?? false,
      isActive: data['isActive'] ?? data['isactive'] ?? data['IsActive'] ?? true,
      createdAt: _parseDateTime(data['createdAt'] ?? data['createdat'] ?? data['CreatedAt']),
      updatedAt: _parseDateTime(data['updatedAt'] ?? data['updatedat'] ?? data['UpdatedAt']),
    );
  }

  /// DateTime parse helper - hem String hem Timestamp destekler
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    
    // Eğer zaten DateTime ise
    if (value is DateTime) return value;
    
    // Eğer String ise (ISO8601)
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return null;
      }
    }
    
    // Firestore Timestamp için - eğer kullanıyorsanız
    // if (value is Timestamp) return value.toDate();
    
    return null;
  }

  /// Copy with method
  AddressModel copyWith({
    String? id,
    String? userId,
    String? addressType,
    String? title,
    String? firstName,
    String? lastName,
    String? phone,
    String? email,
    String? country,
    String? city,
    String? district,
    String? neighborhood,
    String? addressLine1,
    String? addressLine2,
    String? postalCode,
    bool? isDefault,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AddressModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      addressType: addressType ?? this.addressType,
      title: title ?? this.title,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      country: country ?? this.country,
      city: city ?? this.city,
      district: district ?? this.district,
      neighborhood: neighborhood ?? this.neighborhood,
      addressLine1: addressLine1 ?? this.addressLine1,
      addressLine2: addressLine2 ?? this.addressLine2,
      postalCode: postalCode ?? this.postalCode,
      isDefault: isDefault ?? this.isDefault,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return '$addressLine1, $district, $city, $country ($postalCode)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AddressModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}