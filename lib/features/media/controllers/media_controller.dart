import 'dart:typed_data';

import 'package:cwt_ecommerce_admin_panel/features/personalization/controllers/user_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dropzone/flutter_dropzone.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../data/repositories/media/media_repository.dart';
import '../../../utils/constants/enums.dart';
import '../../../utils/constants/image_strings.dart';
import '../../../utils/constants/text_strings.dart';
import '../models/image_model.dart';

/// Controller for managing media operations
class MediaController extends GetxController {
  static MediaController get instance => Get.find();

  DropzoneViewController? dropzoneController;
  final RxBool dropzoneReady = false.obs;

// Reset when sidebar closes so it re-initializes cleanly
  void resetDropzone() {
    dropzoneController = null;
    dropzoneReady.value = false;
  }

  // Lists to store additional product images
  final int loadMoreCount = 25;
  final int initialLoadCount = 20;
  final RxBool loading = false.obs;
  final RxBool showImagesUploaderSection = false.obs;

  final RxList<ImageModel> selectedImagesToUpload = <ImageModel>[].obs;
  final MediaRepository mediaRepository = Get.find<MediaRepository>();

  final RxList<ImageModel> productImages = <ImageModel>[].obs;

  final Rx<String> productId = ''.obs;

  /// Select Local Images on Button Press
  Future<void> selectLocalImages() async {
    try {
      if (dropzoneController == null) {
        TNotificationOverlay.error(
          context: Get.context!,
          title: 'Dropzone not initialized yet',
        );
        return;
      }
      final files = await dropzoneController!
          .pickFiles(multiple: true, mime: ['image/jpeg', 'image/png']);

      if (files.isNotEmpty) {
        for (var file in files) {
          // Retrieve file data as Uint8List
          final bytes = await dropzoneController!.getFileData(file);

          // Extract file metadata
          final filename = await dropzoneController!.getFilename(file);
          final mimeType = await dropzoneController!.getFileMIME(file);

          final image = ImageModel(
            url: '',
            folder: '',
            isMainImage: false,
            uploadedBy: '',
            filename: filename,
            contentType: mimeType,
            localImageToDisplay: Uint8List.fromList(bytes),
          );

          selectedImagesToUpload.add(image);
        }
      }
    } catch (e) {
      TNotificationOverlay.error(context: Get.context!, title: e.toString());
    }
  }

  Future<List<ImageModel>?> selectImagesFromMedia({
    bool allowMultipleSelection = false,
    List<String>? alreadySelectedUrls,
  }) async {
    try {
      await selectLocalImages();

      if (selectedImagesToUpload.isEmpty) return null;

      if (!allowMultipleSelection) {
        return [selectedImagesToUpload.first];
      }

      return selectedImagesToUpload;
    } catch (e) {
      TNotificationOverlay.error(
        context: Get.context!,
        title: e.toString(),
      );
      return null;
    }
  }

  /// Upload Images Confirmation Popup
  void uploadImagesConfirmation() {
    /// Confirmation Popup
    TDialogs.defaultDialog(
      context: Get.context!,
      title: TTexts.uploadImages.tr,
      confirmText: TTexts.uploadImages.tr,
      onConfirm: () async => await uploadImages(),
      content: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '${TTexts.areYouSureUploadImages.tr} '),
          ],
        ),
      ),
    );
  }

  /// Upload Images
  Future<void> uploadImages() async {
    try {
      Get.back(); // close confirmation
      uploadImagesLoader();

      // Faz 23 — `superAdmin` de yönetici sayılır (eski kontrol onu dışarıda
      // bırakıyordu). Ürün görseli yazma yetkisi API'de rol + kapsamla
      // uygulanıyor (Faz 20).
      final role = UserController.instance.user.value.role;
      if (role != AppRole.admin && role != AppRole.superAdmin) {
        throw 'You are not authorized to modify product images';
      }

      if (productId.value.isEmpty) {
        throw 'Product ID is not set. Please try again.';
      }

      for (int i = selectedImagesToUpload.length - 1; i >= 0; i--) {
        final selectedImage = selectedImagesToUpload[i];

        final uploadedImage = await mediaRepository.uploadImageFile(
          fileData: selectedImage.localImageToDisplay!,
          mimeType: selectedImage.contentType!,
          path: productId.value, // 🔥 productId instead of folder
          imageName: selectedImage.filename,
        );

        if (uploadedImage.url.isEmpty) continue;

        selectedImagesToUpload.removeAt(i);
        productImages.insert(0, uploadedImage);
      }

      Get.back();
      TFullScreenLoader.stopLoading();
    } catch (e) {
      TFullScreenLoader.stopLoading();
      TNotificationOverlay.error(
        context: Get.context!,
        title: 'Error Uploading Images',
        subTitle: e.toString(),
      );
    }
  }

  /// Upload Images Loader
  void uploadImagesLoader() {
    TDialogs.defaultDialog(
      canPop: false,
      hideActions: true,
      context: Get.context!,
      title: 'Uploading Images',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(TImages.uploadingImageIllustration,
              height: 300, width: 300),
          SizedBox(height: TSizes().spaceBtwItems),
          const Text(TTexts.uploadingImagesSitTight),
        ],
      ),
    );
  }

  /// Popup Confirmation to remove cloud image
  void removeCloudImageConfirmation(ImageModel image) {
    // Delete Confirmation
    TDialogs.defaultDialog(
      context: Get.context!,
      content: Text(TTexts.deleteImageConfirm.tr),
      onConfirm: () {
        // Close the previous Dialog Image Popup
        Get.back();

        removeCloudImage(image);
      },
    );
  }

  /// Function to remove cloud image
  Future<void> removeCloudImage(ImageModel image) async {
    try {
      Get.back(); // close confirmation dialog

      // Show loader
      Get.defaultDialog(
        title: '',
        barrierDismissible: false,
        backgroundColor: Colors.transparent,
        content: const PopScope(
          canPop: false,
          child: SizedBox(
            width: 150,
            height: 150,
            child: TCircularLoader(),
          ),
        ),
      );

      // Faz 23 — `superAdmin` de yönetici sayılır (eski kontrol onu dışarıda
      // bırakıyordu). Ürün görseli yazma yetkisi API'de rol + kapsamla
      // uygulanıyor (Faz 20).
      final role = UserController.instance.user.value.role;
      if (role != AppRole.admin && role != AppRole.superAdmin) {
        throw 'You are not authorized to modify product images';
      }

      // 🔥 Direct API call (product scoped)
      await mediaRepository.deleteImage(image);

      // Remove from local list
      productImages.remove(image);

      Get.back(); // close loader

      TNotificationOverlay.success(
        context: Get.context!,
        title: TTexts.imageDeleted.tr,
        subTitle: TTexts.imageDeletedSuccess.tr,
      );
    } catch (e) {
      Get.back(); // ensure loader closes

      TNotificationOverlay.error(
        context: Get.context!,
        title: TTexts.ohSnap.tr,
        subTitle: e.toString(),
      );
    }
  }
}
