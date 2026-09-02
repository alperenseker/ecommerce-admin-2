import 'package:cwt_ecommerce_admin_panel/features/media/models/image_model.dart';
import 'package:cwt_ecommerce_admin_panel/features/media/screens/media/widgets/media_uploader.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../media/controllers/media_controller.dart';
// import '../../../media/models/image_model.dart';
import '../../models/product_variation_model.dart';

class ProductImagesController extends GetxController {
  // Singleton instance
  static ProductImagesController get instance => Get.find();

  // Rx Observables for the selected thumbnail image
  Rx<String?> selectedThumbnailImageUrl = Rx<String?>(null);

  // Lists to store additional product images
  // final RxList<String> additionalProductImagesUrls = <String>[].obs;

  final mediaController = Get.find<MediaController>();

  /// Function to remove Product image
  Future<void> removeImage(int index) async {
    mediaController.productImages.removeAt(index);
  }

  /// Pick Thumbnail Image from Media
  void selectThumbnailImage() async {
    final controller = Get.find<MediaController>();

    // Reset previous selection
    controller.selectedImagesToUpload.clear();

    // Show MediaUploader dialog
    await Get.dialog(
      Dialog(
        child: MediaUploader(isSideBar: false),
      ),
    );

    // Wait a bit for the user to interact (optional)
    await Future.delayed(Duration(milliseconds: 500));

    // Set the selected thumbnail
    if (controller.selectedImagesToUpload.isNotEmpty) {
      selectedThumbnailImageUrl.value =
          controller.selectedImagesToUpload.first.url;
      debugPrint(
          'Selected Thumbnail URL --: ${selectedThumbnailImageUrl.value}');
      controller.selectedImagesToUpload.clear();
    }
  }

  /// Pick Variation Image from Media
  void selectVariationImage(ProductVariationModel variation) async {
    final controller = Get.find<MediaController>();

    // Reset previous selection
    controller.selectedImagesToUpload.clear();

    // Show MediaUploader dialog
    await Get.dialog(
      Dialog(
        child: MediaUploader(isSideBar: false),
      ),
    );

    // Wait a bit for the user to interact (optional)
    await Future.delayed(Duration(milliseconds: 500));

    // Set the selected image for the variation
    if (controller.selectedImagesToUpload.isNotEmpty) {
      variation.image.value = controller.selectedImagesToUpload.first.url;
      controller.selectedImagesToUpload.clear();
    }
  }

  Future<void> selectMultipleProductImages({String? productId}) async {
    final mediaController = Get.find<MediaController>();

    mediaController.productId.value =
        productId ?? ''; // Set productId in MediaController

    // Clear previous selection
    mediaController.selectedImagesToUpload.clear();

    print(mediaController.selectedImagesToUpload);

    // Show uploader dialog
    await Get.dialog<List<ImageModel>>(
      Dialog(
        child: MediaUploader(isSideBar: false),
      ),
    );

    // If user selected images
    if (mediaController.selectedImagesToUpload.isNotEmpty) {
      // For "creating" products: just store locally in additionalProductImagesUrls
      // For "editing" products: you can also immediately upload if productId exists
      mediaController.productImages.assignAll([
        ...mediaController.productImages,
        ...mediaController.selectedImagesToUpload.map((e) => e),
      ]);

      // Optional: upload immediately if productId exists
      if (productId != null) {
        await mediaController.uploadImages();
      }

      mediaController.selectedImagesToUpload.clear();
    }
  }
}
