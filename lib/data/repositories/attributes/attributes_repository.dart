import 'package:get/get.dart';
import '../../../features/data_management/models/attribute_model.dart';
import '../../abstract/base_repository.dart';

/// Data-source-agnostic contract
abstract class AttributeRepository
    extends TBaseRepositoryController<AttributeModel> {
  static AttributeRepository get instance => Get.find();
}
