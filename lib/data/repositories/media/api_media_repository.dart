import 'dart:convert';
import 'dart:typed_data';
import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Response, FormData, MultipartFile;

import '../../../features/media/models/image_model.dart';
import '../../../utils/constants/enums.dart';
import '../../../utils/constants/text_strings.dart';
import '../media/media_repository.dart';

class ApiMediaRepository extends TApiRepositoryController<ImageModel>
    implements MediaRepository {
  static ApiMediaRepository get instance =>
      Get.isRegistered<ApiMediaRepository>()
          ? Get.find<ApiMediaRepository>()
          : Get.put(ApiMediaRepository());

  ApiMediaRepository()
      : super(
          fromJson: (json) => ImageModel.fromJson(json),
          toJson: (item) => {
            'ProductId': item.id,
            'ImageUrl': item.url,
            'IsMainImage': item.isMainImage,

            // Default to null if not provided, as these are old fields
            'folder': item.folder,
            'sizeBytes': item.sizeBytes,
            'filename': item.filename,
            'fullPath': item.fullPath,
            'createdAt': item.createdAt?.toUtc(),
            'contentType': item.contentType,
            'mediaCategory': item.mediaCategory,
            'uploadedBy': item.uploadedBy,
            'storageType': item.storageType?.name,
          },
          getId: (item) => item.id,
        );

  @override
  String getEndpoint() => 'media';

  String _productEndpoint(String productId) =>
      '${getEndpoint()}/product/$productId/images';


  T _unwrap<T>(Response response, T Function(dynamic data) mapper) {
    final body = response.data as Map<String, dynamic>;
    if (body['Success'] == true) {
      return mapper(body['Data']);
    }
    throw body['Message'] ?? 'API returned success=false';
  }

  @override
  Future<ImageModel> uploadImageFile({
    required Uint8List fileData,
    required String mimeType,
    required String path,
    required String imageName,
    bool setAsMain = false,
  }) async {
    try {
      print(MultipartFile.fromBytes(
          fileData,
          filename: imageName,
          contentType: DioMediaType.parse(mimeType),
        ));
      print(path);

      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          fileData,
          filename: imageName,
          contentType: DioMediaType.parse(mimeType),
        ),
        'setAsMain': setAsMain,
      });

      final response = await dio.post(
        _productEndpoint(path),
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      return _unwrap(response, (data) {
        final map = data as Map<String, dynamic>;
        return ImageModel.fromJson(map);
      });
    } catch (e) {
      print(e);
      throw handleException(e);
    }
  }

  @override
  Future<List<ImageModel>> convertDrawingPdf({
    required Uint8List fileData,
    required String fileName,
  }) async {
    try {
      final response = await dio.post(
        '${getEndpoint()}/drawing-pdf',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            fileData,
            filename: fileName,
            contentType: DioMediaType('application', 'pdf'),
          ),
        }),
        options: Options(contentType: 'multipart/form-data'),
      );

      return _unwrap<List<ImageModel>>(
        response,
        (data) => (data as List)
            .cast<Map<String, dynamic>>()
            .map((image) => ImageModel(
                  url: '',
                  isMainImage: false,
                  filename: image['FileName'] ?? '',
                  contentType: image['ContentType'],
                  localImageToDisplay: base64Decode(image['Data']),
                ))
            .toList(),
      );
    } catch (e) {
      final body = e is DioException ? e.response?.data : null;
      throw switch (body is Map ? body['ErrorCode'] : null) {
        'pdf_invalid' => TTexts.pdfInvalid.tr,
        'pdf_too_large' => TTexts.pdfTooLarge.tr,
        _ => describeApiError(e),
      };
    }
  }

  @override
  Future<ImageModel> uploadImageFileInStorage({
    required Uint8List fileData,
    required String mimeType,
    required String path,
    required String imageName,
  }) =>
      uploadImageFile(
        fileData: fileData,
        mimeType: mimeType,
        path: path,
        imageName: imageName,
      );

  @override
  Future<void> deleteImage(ImageModel image) async {
    try {
      final productId = getId(image);

      final response = await dio.delete(
        _productEndpoint(productId),
        data: {'ImageUrl': image.url},
      );

      _unwrap(response, (data) => data);
    } catch (e) {
      throw handleException(e);
    }
  }


  @override
  Future<void> deleteFileFromStorage(ImageModel image) => deleteImage(image);

  @override
  Future<List<String>> reorderImages({
    required String productId,
    required List<String> orderedImageUrls,
  }) async {
    try {
      final response = await dio.put(
        '${_productEndpoint(productId)}/reorder',
        data: orderedImageUrls,
      );

      return _unwrap(
        response,
        (data) => (data as List).cast<String>(),
      );
    } catch (e) {
      print(e);
      throw handleException(e);
    }
  }

  Future<void> setMainImage({
    required String productId,
    required String imageUrl,
  }) async {
    try {
      final response = await dio.put(
        '${_productEndpoint(productId)}/set-main',
        data: {'ImageUrl': imageUrl},
      );

      _unwrap(response, (data) => data);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<List<ImageModel>> fetchImages(
      MediaCategory mediaCategory, int loadCount) async {
    throw UnsupportedError(
      'fetchImages by MediaCategory is not supported by this API. '
      'Use a product-scoped endpoint instead.',
    );
  }

  @override
  Future<List<ImageModel>> loadMoreImages(
    MediaCategory mediaCategory,
    int loadCount,
    DateTime lastFetchedDate,
  ) async {
    throw UnsupportedError(
      'loadMoreImages by MediaCategory is not supported by this API.',
    );
  }

  @override
  Future<List<ImageModel>> fetchAllImages() async {
    throw UnsupportedError(
      'fetchAllImages is not supported by this API. '
      'Fetch images per product instead.',
    );
  }

  @override
  Future<List<ImageModel>> fetchImagesFromDatabase(
          MediaCategory mediaCategory, int loadCount) =>
      fetchImages(mediaCategory, loadCount);

  @override
  Future<List<ImageModel>> loadMoreImagesFromDatabase(
    MediaCategory mediaCategory,
    int loadCount,
    DateTime lastFetchedDate,
  ) =>
      loadMoreImages(mediaCategory, loadCount, lastFetchedDate);
}
