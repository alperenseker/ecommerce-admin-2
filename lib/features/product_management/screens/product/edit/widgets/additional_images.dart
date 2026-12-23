import 'package:cwt_ecommerce_admin_panel/features/media/controllers/media_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/product/edit_product_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/image_strings.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/product/product_images_controller.dart';

class ProductAdditionalImages extends StatelessWidget {
  const ProductAdditionalImages({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ProductImagesController());
    final mediaController = Get.find<MediaController>();
    final editProductController = Get.put(EditProductController());
    return Obx(
      () => TContainer(
        child: Column(
          children: [
            TTextWithIcon(
                text: TTexts.additionalImages.tr, icon: Iconsax.picture_frame),
            SizedBox(height: TSizes().spaceBtwItems),
            SizedBox(
              height: 300,
              child: Column(
                children: [
                  // Section to Add Additional Product Images
                  Expanded(
                    flex: 3,
                    child: GestureDetector(
                      onTap: () => controller.selectMultipleProductImages(
                          productId: editProductController.productId.value),
                      child: Image.asset(TImages.defaultMultiImageIcon,
                          width: 220, height: 220),
                    ),
                  ),

                  // Section to Display Uploaded Images
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                            flex: 2,
                            child: _uploadedImagesOrEmptyList(
                                mediaController, controller)),
                        SizedBox(width: TSizes().spaceBtwItems / 2),

                        // Add More Images Button
                        TContainer(
                          width: 80,
                          height: 80,
                          showBorder: true,
                          borderColor: TColors().grey,
                          backgroundColor: TColors().white,
                          onTap: () => controller.selectMultipleProductImages(
                              productId: editProductController.productId.value),
                          child: const Center(child: Icon(Iconsax.add)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget to Display Either Uploaded Images or Empty List
  Widget _uploadedImagesOrEmptyList(
      MediaController controller, ProductImagesController imagesController) {
    return controller.productImages.isNotEmpty
        ? _uploadedImages(controller, imagesController)
        : emptyList();
  }

  // Widget to Display Empty List Placeholder
  Widget emptyList() {
    return ListView.separated(
      itemCount: 6,
      scrollDirection: Axis.horizontal,
      separatorBuilder: (context, index) =>
          SizedBox(width: TSizes().spaceBtwItems / 2),
      itemBuilder: (context, index) => TContainer(
          backgroundColor: TColors().lightBackground, width: 80, height: 80),
    );
  }

  // Widget to Display Uploaded Images
  ListView _uploadedImages(
      MediaController controller, ProductImagesController imagesController) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: controller.productImages.length,
      separatorBuilder: (context, index) =>
          SizedBox(width: TSizes().spaceBtwItems / 2),
      itemBuilder: (context, index) {
        final image = controller.productImages[index].url;
        return TImageUploader(
          top: 0,
          right: 0,
          width: 80,
          height: 80,
          left: null,
          bottom: null,
          image: image,
          icon: Iconsax.trash,
          imageType: ImageType.network,
          onIconButtonPressed: () => imagesController.removeImage(index),
        );
      },
    );
  }
}
