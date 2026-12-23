import 'package:flutter/material.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart' as TNotificationOverlay;
import 'package:flutter_dropzone/flutter_dropzone.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../common/widgets/images/averaged_resize_image.dart';
import '../../../../../utils/constants/image_strings.dart';
import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/media_controller.dart';

class MediaUploader extends StatelessWidget {
  const MediaUploader({
    super.key,
    this.isSideBar = false,
  });

  final bool isSideBar;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MediaController>();

    return TContainer(
      showShadow: true,
      borderRadius: isSideBar ? const BorderRadius.all(Radius.zero) : null,
      width: TDeviceUtils.isMobileScreen(context)
          ? TDeviceUtils.getScreenWidth(context)
          : 500,
      height: TDeviceUtils.getScreenHeight(context) * 0.7,
      backgroundColor: TColors().white,
      padding: EdgeInsets.all(TSizes().defaultSpace),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            if (isSideBar)
              Column(
                children: [
                  SizedBox(height: TSizes().appBarHeight),
                  Row(
                    children: [
                      IconButton(
                          onPressed: () => controller
                              .showImagesUploaderSection.value = false,
                          icon: const Icon(Iconsax.close_circle)),
                      SizedBox(width: TSizes().spaceBtwItems),
                      Text(TTexts.uploadImages.tr,
                          style: Theme.of(context).textTheme.headlineMedium),
                    ],
                  ),
                ],
              ),
            SizedBox(height: TSizes().spaceBtwSections),

            // // Drop Zone
            TContainer(
              height: 250,
              showBorder: true,
              borderColor: TColors().borderPrimary,
              backgroundColor: TColors().white,
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        DropzoneView(
                          mime: MediaController.acceptedMimeTypes,
                          cursor: CursorType.Default,
                          operation: DragOperation.copy,
                          onCreated: (ctrl) {
                            print('Dropzone created!'); // <--- should print
                            controller.dropzoneController = ctrl;
                            controller.dropzoneReady.value = true;
                          },
                          onLoaded: () => print('Zone loaded'),
                          onError: (ev) => print('Zone error: $ev'),
                          onHover: () {
                            print('Zone hovered');
                          },
                          onLeave: () {
                            print('Zone left');
                          },
                          onDropFile: (DropzoneFileInterface ev) async {
                            if (controller.dropzoneController == null) {
                              TNotificationOverlay.error;
                              return;
                            }

                            await controller.addLocalFile(ev);
                          },
                          onDropInvalid: (ev) =>
                              print('Zone invalid MIME: $ev'),
                          onDropFiles: (ev) async {
                            print('Zone drop multiple: $ev');
                          },
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(TImages.defaultMultiImageIcon,
                                width: 50, height: 50),
                            SizedBox(height: TSizes().spaceBtwItems),
                            Text(TTexts.dragAndDropImagesHere.tr),
                            Text(TTexts.acceptedImageFiles.tr,
                                style: Theme.of(context).textTheme.bodySmall),
                            SizedBox(height: TSizes().spaceBtwItems),
                            Obx(() => OutlinedButton(
                                  onPressed: controller.dropzoneReady.value
                                      ? () => controller.selectLocalImages()
                                      : null, // greyed out until dropzone is ready
                                  child: Text(TTexts.selectImages.tr),
                                )),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: TSizes().spaceBtwSections),

            // PDF görsele çevrilirken
            Obx(() => controller.pdfsInProgress.value == 0
                ? const SizedBox.shrink()
                : Padding(
                    padding: EdgeInsets.only(bottom: TSizes().spaceBtwItems),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: TSizes().spaceBtwItems),
                        Text(TTexts.preparingPdfImages.tr),
                      ],
                    ),
                  )),

            // Show locally selected images
            Obx(() => (controller.selectedImagesToUpload.isNotEmpty)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.start,
                        spacing: TSizes().spaceBtwItems / 2,
                        runSpacing: TSizes().spaceBtwItems / 2,
                        children: controller.selectedImagesToUpload
                            .where((image) => image.localImageToDisplay != null)
                            .map((element) => Stack(
                                  children: [
                                    Container(
                                      width: 140,
                                      height: 140,
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: TColors().lightBackground,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image(
                                          image: AveragedResizeImage(
                                            MemoryImage(
                                                element.localImageToDisplay!),
                                            width: 280,
                                          ),
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: TSizes().sm / 2,
                                      right: TSizes().sm / 2,
                                      child: TIcon(
                                        icon: Iconsax.trash,
                                        size: TSizes().md,
                                        color: Colors.white,
                                        backgroundColor: TColors()
                                            .primary
                                            .withValues(alpha: 0.9),
                                        onPressed: () => controller
                                            .selectedImagesToUpload
                                            .remove(element),
                                      ),
                                    ),
                                  ],
                                ))
                            .toList(),
                      ),
                      SizedBox(height: TSizes().spaceBtwSections),
                      SizedBox(
                        width: double.infinity,
                        // PDF çevrilirken kapalı: sonuç yükleme sürerken gelirse
                        // pencereyle birlikte kaybolurdu.
                        child: ElevatedButton(
                            onPressed: controller.pdfsInProgress.value > 0
                                ? null
                                : () => controller.uploadImagesConfirmation(),
                            child: Text(TTexts.uploadImages.tr)),
                      )
                    ],
                  )
                : controller.pdfsInProgress.value > 0
                    ? const SizedBox.shrink()
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Iconsax.box_search,
                                  color: TColors().primary, size: 80),
                              SizedBox(height: TSizes().spaceBtwItems),
                              Text(TTexts.itsEmptyHere.tr,
                                  style: Theme.of(context).textTheme.bodyMedium),
                            ],
                          ),
                        ],
                      )),
            SizedBox(height: isSideBar ? null : TSizes().spaceBtwSections),
          ],
        ),
      ),
    );
  }
}
