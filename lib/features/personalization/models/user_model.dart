import 'package:cwt_ecommerce_admin_panel/features/personalization/models/address_model.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/models/order_model.dart';
import 'package:t_utils/utils/constants/enums.dart';
import 'package:t_utils/utils/formatters/formatter.dart';

import '../../../utils/constants/enums.dart';

class UserModel {
  final String id;
  String firstName;
  String lastName;
  String userName;
  String email;
  String phoneNumber;
  String profilePicture;
  AppRole role;

  DateTime? createdAt;
  DateTime? updatedAt;

  bool? isProfileActive;
  bool isEmailVerified;
  VerificationStatus verificationStatus;

  int points;
  int orderCount;
  String deviceToken;

  List<OrderModel>? orders;
  List<AddressModel>? addresses;
  List<String>? reviewedProducts;

  UserModel({
    required this.id,
    required this.email,
    this.firstName = '',
    this.lastName = '',
    this.userName = '',
    this.phoneNumber = '',
    this.profilePicture = '',
    this.role = AppRole.admin,
    this.createdAt,
    this.updatedAt,
    this.deviceToken = '',
    required this.isEmailVerified,
    this.isProfileActive,
    this.points = 0,
    this.orderCount = 0,
    this.verificationStatus = VerificationStatus.unknown,
    this.orders,
    this.addresses,
    this.reviewedProducts,
  });

  /// Helper methods
  String get fullName => '$firstName $lastName';

  String get formattedPhoneNo => TFormatter.formatPhoneNumber(phoneNumber);

  String get formattedDate => TFormatter.formatDateAndTime(createdAt);

  String get formattedUpdatedAtDate => TFormatter.formatDateAndTime(updatedAt);

  /// Static function to create an empty user model.
  static UserModel empty() => UserModel(
      id: '',
      email: '',
      isEmailVerified: false,
      isProfileActive: false); // Default createdAt to current time

  /// Convert model to JSON structure for storing data in Firebase.
  Map<String, dynamic> toJson() {
    return {
      "userId": id,
      'name': firstName,
      'surname': lastName,
      'userName': userName,
      'email': email,
      'phone': phoneNumber,
      'profileImage': profilePicture,
      'role': role.name.toString(),
      'isEmailVerified': isEmailVerified,
      'isProfileActive': isProfileActive,
      'points': points,
      'orderCount': orderCount,
      'deviceToken': deviceToken,
      'reviewedProducts': reviewedProducts,
      'verificationStatus': verificationStatus.name,
      'createdAt': createdAt,
      'updatedAt': DateTime.now(),
    };
  }

  factory UserModel.fromJson(String id, Map<String, dynamic> data) {
    return UserModel(
      id: data['userId'] ?? id,
      firstName: data.containsKey('name') ? data['name'] ?? '' : '',
      lastName: data.containsKey('surname') ? data['surname'] ?? '' : '',
      userName: data.containsKey('userName') ? data['userName'] ?? '' : '',
      email: data.containsKey('email') ? data['email'] ?? '' : '',
      phoneNumber: data.containsKey('phone') ? data['phone'] ?? '' : '',
      profilePicture: data.containsKey('profileImage') ? data['profileImage'] ?? '' : '',
      role: data.containsKey('role') ? (_mapRoleStringToEnum(data['role'] ?? '')) : AppRole.admin,
      
      createdAt: data.containsKey('CreatedAt') 
          ? _parseDateTime(data['CreatedAt']) 
          : DateTime.now(),
      updatedAt: data.containsKey('UpdatedAt') 
          ? _parseDateTime(data['UpdatedAt']) 
          : DateTime.now(),
      
      points: data.containsKey('points') ? data['points'] ?? 0 : 0,
      orderCount: data.containsKey('orderCount') ? data['orderCount'] ?? 0 : 0,
      deviceToken: data.containsKey('deviceToken') ? data['deviceToken'] ?? '' : '',
      isEmailVerified: data.containsKey('isEmailVerified') ? data['isEmailVerified'] ?? false : false,
      isProfileActive: data.containsKey('isProfileActive') ? data['isProfileActive'] ?? false : false,
      reviewedProducts: data.containsKey('reviewedProducts') ? List<String>.from(data['reviewedProducts'] ?? []) : null,
      verificationStatus: data.containsKey('verificationStatus') 
          ? _mapVerificationStringToEnum(data['verificationStatus'] ?? '') 
          : VerificationStatus.pending,
    );
  }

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

  // Utility to map a role string to the Roles enum
  static VerificationStatus _mapVerificationStringToEnum(String verification) {
    switch (verification) {
      case 'pending':
        return VerificationStatus.pending;
      case 'approved':
        return VerificationStatus.approved;
      case 'rejected':
        return VerificationStatus.rejected;
      case 'submitted':
        return VerificationStatus.submitted;
      case 'underReview':
        return VerificationStatus.underReview;
      default:
        return VerificationStatus.unknown;
    }
  }

  // Utility to map a role string to the Roles enum
  static AppRole _mapRoleStringToEnum(String role) {
    switch (role) {
      case 'superAdmin':
        return AppRole.superAdmin;
      case 'admin':
        return AppRole.admin;
      case 'user':
        return AppRole.user;
      default:
        return AppRole.unknown;
    }
  }
}
