import 'dart:typed_data';

import 'package:get/get_rx/src/rx_types/rx_types.dart';
import 'package:t_utils/t_utils.dart';

import '../../../utils/constants/enums.dart';

/// Model class representing user data.
class ImageModel {
  String id;
  final String url;
  bool isMainImage;
  final String? folder;
  final int? sizeBytes;
  String? mediaCategory;
  final String filename;
  final String? fullPath;
  final String? uploadedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? contentType;
  StorageType? storageType;

  // Not Mapped
  // final File? file;
  RxBool isSelected = false.obs;
  final Uint8List? localImageToDisplay;

  /// Constructor for ImageModel.
  ImageModel({
    this.id = '',
    required this.url,
    required this.isMainImage,
    this.folder = '',
    this.filename = '',
    this.uploadedBy = '',
    this.sizeBytes,
    this.fullPath,
    this.createdAt,
    this.updatedAt,
    this.contentType,
    // this.file,
    this.localImageToDisplay,
    this.mediaCategory = '',
    this.storageType,
  });

  /// Static function to create an empty user model.
  static ImageModel empty() => ImageModel(
      url: '',
      folder: '',
      filename: '',
      uploadedBy: '',
      isMainImage: false);

  String get createdAtFormatted => TFormatter.formatDateAndTime(createdAt);

  String get updatedAtFormatted => TFormatter.formatDateAndTime(updatedAt);

  /// Convert to Json to Store in DB
  Map<String, dynamic> toJson() {
    return {
      'ProductId': id,
      'ImageUrl': url,
      'IsMainImage': isMainImage,

      // Default to null if not provided, as these are old fields
      'folder': folder,
      'sizeBytes': sizeBytes,
      'filename': filename,
      'fullPath': fullPath,
      'createdAt': createdAt?.toUtc(),
      'contentType': contentType,
      'mediaCategory': mediaCategory,
      'uploadedBy': uploadedBy,
      'storageType': storageType?.name,
    };
  }

  factory ImageModel.fromJson(Map<String, dynamic> data) {
    // Map JSON Record to the Model
    return ImageModel(
      id: data['ProductId'] ?? '',
      url: data['ImageUrl'] ?? '',
      isMainImage: data['IsMainImage'] ?? false,

      // Default to null if not provided, as these are old fields
      folder: data['folder'] ?? '',
      sizeBytes: data['sizeBytes'] ?? 0,
      filename: data['filename'] ?? '',
      fullPath: data['fullPath'] ?? '',
      createdAt:
          data.containsKey('createdAt') ? data['createdAt']?.toDate() : null,
      updatedAt:
          data.containsKey('updatedAt') ? data['updatedAt']?.toDate() : null,
      contentType: data['contentType'] ?? '',
      mediaCategory: data['mediaCategory'] ?? '',
      uploadedBy:
          data.containsKey('uploadedBy') ? data['uploadedBy'] ?? '' : '',
      storageType: data.containsKey('storageType')
          ? (data['storageType'] ?? '') == StorageType.api.name
              ? StorageType.api
              : StorageType.supabase
          : null,
    );
  }
}
