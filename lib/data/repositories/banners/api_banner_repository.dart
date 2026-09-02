import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/banners/banners_repository.dart';
import 'package:get/get.dart';
import '../../../features/promotion_management/models/banner_model.dart';

class ApiBannerRepository extends TApiRepositoryController<BannerModel>
    implements BannerRepository {
  static ApiBannerRepository get instance => Get.find();

  ApiBannerRepository()
      : super(
          fromJson: (json) => BannerModel.fromJson(
            json['id']?.toString() ?? '',
            {
              'imageUrl':    json['imageUrl']    ?? json['ImageUrl']    ?? '',
              'title':       json['title']       ?? json['Title']       ?? '',
              'description': json['description'] ?? json['Description'] ?? '',
              'targetType':  json['targetType']  ?? json['TargetType']  ?? 'homeScreen',
              'targetId':    json['targetId']    ?? json['TargetId'],
              'targetTitle': json['targetTitle'] ?? json['TargetTitle'],
              'customUrl':   json['customUrl']   ?? json['CustomUrl'],
              'isActive':    json['isActive']    ?? json['IsActive']    ?? true,
              'isFeatured':  json['isFeatured']  ?? json['IsFeatured']  ?? false,
              'startDate':   json['startDate']   ?? json['StartDate'],
              'endDate':     json['endDate']     ?? json['EndDate'],
              'clicks':      json['clicks']      ?? json['Clicks']      ?? 0,
              'createdAt':   json['createdAt']   ?? json['CreatedAt'],
              'updateAt':    json['updatedAt']   ?? json['UpdatedAt'],
            },
          ),
          toJson: (item) => {
            'ImageUrl':    item.imageUrl,
            'Title':       item.title,
            'Description': item.description,
            'TargetType':  item.targetType.name,
            'TargetId':    item.targetId ?? '',
            'TargetTitle': item.targetTitle ?? '',
            'CustomUrl':   item.customUrl ?? '',
            'IsActive':    item.isActive,
            'IsFeatured':  item.isFeatured,
            'StartDate':   item.startDate?.toIso8601String(),
            'EndDate':     item.endDate?.toIso8601String(),
          },
          getId: (item) => item.id,
        );

  @override
  String getEndpoint() => 'banners';
}
