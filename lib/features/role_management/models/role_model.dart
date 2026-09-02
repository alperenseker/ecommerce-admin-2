import '../../../utils/constants/enums.dart';

class RoleModel {
  String id;
  AppRole role;
  List<Permission> permissions;

  RoleModel({
    required this.id,
    required this.role,
    required this.permissions,
  });

  static RoleModel get empty => RoleModel(id: '', role: AppRole.unknown, permissions: []);

  Map<String, dynamic> toJson() {
    return {
      'Role': role.name,
      'Permissions': permissions.map((e) => e.name).toList(),
    };
  }

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    final roleStr = json['Role'] ?? json['role'] ?? '';
    final permList = (json['Permissions'] ?? json['permissions']) as List<dynamic>? ?? [];

    return RoleModel(
      id: json['Id']?.toString() ?? json['id']?.toString() ?? '',
      role: AppRole.values.firstWhere(
        (e) => e.name == roleStr,
        orElse: () => AppRole.unknown,
      ),
      permissions: permList
          .map((p) => Permission.values.firstWhere(
                (e) => e.name == p.toString(),
                orElse: () => Permission.unknown,
              ))
          .toList(),
    );
  }

  AppRole stringToEnum(String role) {
    return AppRole.values.firstWhere((e) => e.name == role, orElse: () => AppRole.unknown);
  }
}
