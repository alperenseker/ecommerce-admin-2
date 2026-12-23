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

  /// Yükleyicinin kabul ettiği dosyalar. PDF, API'de görsele çevrilir.
  static const List<String> acceptedMimeTypes = [
    'image/jpeg',
    'image/png',
    'application/pdf',
  ];

  /// Şu an görsele çevrilen PDF sayısı.
  final RxInt pdfsInProgress = 0.obs;

  /// Seçilenlerden şimdiye kadar yüklenenler. Yarıda kalan yükleme sürdürülünce
  /// kalanlar bunların ARKASINA eklenir; yoksa kapak değişirdi.
  int _uploadedCount = 0;

  /// Seçim oturumu. Pencere kapandıktan sonra gelen PDF sonucu, pencere yeniden
  /// açılmış olsa bile eski oturuma aittir ve listeye eklenmez.
  int _selection = 0;

  /// Yükleyici penceresi açılırken ve vazgeçilip kapatılınca: önceki seçim,
  /// süren PDF çevirmeleri ve yarım kalan sıra unutulur.
  void startNewSelection() {
    _selection++;
    selectedImagesToUpload.clear();
    pdfsInProgress.value = 0;
    _uploadedCount = 0;
  }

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
          .pickFiles(multiple: true, mime: acceptedMimeTypes);

      final selection = _selection;
      for (var file in files) {
        // PDF çevrilirken pencere kapatıldıysa kalan dosyalar eklenmez.
        if (selection != _selection) return;
        await addLocalFile(file);
      }
    } catch (e) {
      TNotificationOverlay.error(context: Get.context!, title: e.toString());
    }
  }

  /// Seçilen ya da sürüklenen dosyayı yükleme listesine ekler. Teknik çizim
  /// PDF'i önce API'de görsele çevrilir: yalnız ürün (kapak) + föyün tamamı.
  Future<void> addLocalFile(DropzoneFileInterface file) async {
    // Retrieve file data as Uint8List
    final bytes = await dropzoneController!.getFileData(file);

    // Extract file metadata
    final filename = await dropzoneController!.getFilename(file);
    final mimeType = await dropzoneController!.getFileMIME(file);

    if (mimeType == 'application/pdf') {
      await _addDrawingPdf(bytes, filename);
      return;
    }

    selectedImagesToUpload.add(ImageModel(
      url: '',
      folder: '',
      isMainImage: false,
      uploadedBy: '',
      filename: filename,
      contentType: mimeType,
      localImageToDisplay: Uint8List.fromList(bytes),
    ));
  }

  Future<void> _addDrawingPdf(Uint8List bytes, String filename) async {
    final selection = _selection;
    pdfsInProgress.value++;
    try {
      final images = await mediaRepository.convertDrawingPdf(
          fileData: bytes, fileName: filename);

      if (selection == _selection) selectedImagesToUpload.addAll(images);
    } catch (e) {
      if (selection != _selection) return;
      TNotificationOverlay.error(
        context: Get.context!,
        title: filename,
        subTitle: e.toString(),
      );
    } finally {
      if (selection == _selection) pdfsInProgress.value--;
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

      // Baştan sona yüklenir: API görselleri geliş sırasıyla saklıyor ve görseli
      // olmayan ürünün kapağını İLK gelenden yapıyor. Çizim PDF'inde kapak föy
      // değil ürün çizimi olmalı, "Kaydet"e basılmasa bile.
      for (final selectedImage in List.of(selectedImagesToUpload)) {
        final uploadedImage = await mediaRepository.uploadImageFile(
          fileData: selectedImage.localImageToDisplay!,
          mimeType: selectedImage.contentType!,
          path: productId.value, // 🔥 productId instead of folder
          imageName: selectedImage.filename,
        );

        if (uploadedImage.url.isEmpty) continue;

        selectedImagesToUpload.remove(selectedImage);
        productImages.insert(_uploadedCount++, uploadedImage);
      }
      _uploadedCount = 0;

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
