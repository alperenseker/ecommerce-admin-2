import 'package:cwt_ecommerce_admin_panel/common/widgets/images/network_thumb.dart';
import 'package:cwt_ecommerce_admin_panel/features/media/controllers/media_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/product/edit_product_controller.dart';
import '../../../../controllers/product/product_images_controller.dart';

class ProductTitleAndDescription extends StatelessWidget {
  const ProductTitleAndDescription({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<EditProductController>();
    controller.init();
    final imagesController = Get.find<ProductImagesController>();
    final mediaController = Get.find<MediaController>();

    return TContainer(
      child: Form(
        key: controller.titleDescriptionFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TTextWithIcon(
              text: TTexts.basicInformation.tr,
              icon: Iconsax.receipt_edit,
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // Product Images
            Obx(
              () => InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Product Images',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                child: SizedBox(
                  height: 100,
                  child: Row(
                    children: [
                      Expanded(
                        child: ReorderableListView.builder(
                          scrollDirection: Axis.horizontal,
                          buildDefaultDragHandles: false,
                          itemCount: mediaController.productImages.length,
                          onReorder: (oldIndex, newIndex) {
                            if (newIndex > oldIndex) newIndex--;
                            final urls = mediaController.productImages;
                            final item = urls.removeAt(oldIndex);
                            urls.insert(newIndex, item);
                            mediaController.productImages.refresh();
                          },
                          itemBuilder: (context, index) {
                            final imageUrl =
                                mediaController.productImages[index];

                            return ReorderableDragStartListener(
                              key: ValueKey(imageUrl),
                              index: index,
                              child: Padding(
                                padding: EdgeInsets.only(
                                    right: TSizes().spaceBtwItems / 2),
                                child: TContainer(
                                  width: 100,
                                  height: 100,
                                  backgroundColor: TColors().white,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Stack(
                                    children: [
                                      Positioned.fill(
                                        child: TNetworkThumb(
                                          width: 100,
                                          height: 100,
                                          url: imageUrl.url,
                                          backgroundColor:
                                              TColors().lightBackground,
                                        ),
                                      ),

                                      // Drag handle indicator (bottom left)
                                      Positioned(
                                        bottom: 4,
                                        left: 4,
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            color: Colors.black45,
                                            shape: BoxShape.circle,
                                          ),
                                          padding: const EdgeInsets.all(3),
                                          child: const Icon(
                                            Icons.drag_indicator,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                        ),
                                      ),

                                      // Trash icon (top right)
                                      Positioned(
                                        top: 4,
                                        right: 4,
                                        child: GestureDetector(
                                          onTap: () => imagesController
                                              .removeImage(index),
                                          child: Container(
                                            decoration: const BoxDecoration(
                                              color: Colors.black54,
                                              shape: BoxShape.circle,
                                            ),
                                            padding: const EdgeInsets.all(4),
                                            child: const Icon(
                                              Iconsax.trash,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      SizedBox(width: TSizes().spaceBtwItems / 2),

                      // Add button
                      TContainer(
                        width: 100,
                        height: 100,
                        showBorder: true,
                        borderColor: TColors().grey,
                        backgroundColor: TColors().white,
                        onTap: () async {
                          await imagesController.selectMultipleProductImages(
                            productId: controller.productId.value,
                          );
                        },
                        child: const Center(child: Icon(Iconsax.add)),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SizedBox(height: TSizes().spaceBtwItems),

            // Product Title
            TextFormField(
              readOnly: true,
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
