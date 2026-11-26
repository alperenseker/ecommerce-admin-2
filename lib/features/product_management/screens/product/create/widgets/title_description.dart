import 'package:cwt_ecommerce_admin_panel/features/media/controllers/media_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/product/product_images_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/product/create_product_controller.dart';

class ProductTitleAndDescription extends StatelessWidget {
  const ProductTitleAndDescription({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(CreateProductController());
    final imagesController = Get.put(ProductImagesController());
    final mediaController = Get.find<MediaController>();

    return TContainer(
      child: Form(
        key: controller.titleDescriptionFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Basic Information Text
            TTextWithIcon(
              text: TTexts.basicInformation.tr,
              icon: Iconsax.receipt_edit,
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // Product Images
            Obx(
              () {
                final images = mediaController.productImages;
                return InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Product Images',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  child: SizedBox(
                    height: 100,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      separatorBuilder: (context, index) =>
                          SizedBox(width: TSizes().spaceBtwItems / 2),
                      itemCount: images.isNotEmpty ? images.length : 3,
                      itemBuilder: (context, index) {
                        final hasImage = images.length > index;
                        return TContainer(
                          width: 100,
                          height: 100,
                          backgroundColor: TColors().white,
                          borderRadius: BorderRadius.circular(8),
                          child: Stack(
                            children: [
                              // Image or placeholder
                              Positioned.fill(
                                child: hasImage
                                    ? TImageUploader(
                                        width: 100,
                                        height: 100,
                                        image: images[index].url,
                                        imageType: ImageType.network,
                                      )
                                    : Container(),
                              ),
                              // Icon: trash or add
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap: () {
                                    if (hasImage) {
                                      imagesController.removeImage(index);
                                    } else {
                                      imagesController
                                          .selectMultipleProductImages();
                                    }
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      hasImage ? Iconsax.trash : Iconsax.add,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),

            SizedBox(height: TSizes().spaceBtwItems),

            // Product Title
            TextFormField(
              controller: controller.title,
              validator: (value) =>
                  TValidator.validateEmptyText(TTexts.productTitle.tr, value),
              decoration: InputDecoration(
                labelText: TTexts.productTitle.tr,
                prefixIcon: Icon(Iconsax.text),
              ),
            ),
            SizedBox(height: TSizes().spaceBtwInputFields),

            // Product Description
            TextFormField(
              controller: controller.description,
              maxLines: 6,
              minLines: 4,
              decoration: const InputDecoration(
                labelText: 'Product Description',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Description is required';
                }
                return null;
              },
            ),
            SizedBox(height: TSizes().spaceBtwInputFields),

            // Short Description — zorunlu DEĞİL (kullanıcı kararı, 2026-10-28).
            // 1C'den gelmiyor; Stark'ın ürünlerinin hepsinde boştu ve zorunluyken
            // ana "Kaydet" hiçbir Stark ürününde çalışmıyordu. Boşsa site ürün
            // sayfasında alanı gizliyor.
            TextFormField(
              controller: controller.shortDescription,
              maxLines: 3,
              minLines: 2,
              decoration: const InputDecoration(
                labelText: 'Short Description',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
