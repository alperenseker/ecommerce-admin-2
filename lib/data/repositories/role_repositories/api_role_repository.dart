import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/role_repositories/role_repository.dart';
import 'package:get/get.dart';
import '../../../features/role_management/models/role_model.dart';

class ApiRoleRepository extends TApiRepositoryController<RoleModel>
    implements RoleRepository {
  static ApiRoleRepository get instance => Get.find();

  ApiRoleRepository()
      : super(
          fromJson: (json) => RoleModel.fromJson(json),
          toJson: (item) => {
            'Role': item.role.name,
            'Permissions': item.permissions.map((e) => e.name).toList(),
          },
          getId: (item) => item.id,
        );

  @override
  String getEndpoint() => 'roles';
}
