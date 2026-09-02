import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart' as TNotificationOverlay;
import 'package:flutter_dropzone/flutter_dropzone.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/image_strings.dart';
import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/media_controller.dart';
import '../../../models/image_model.dart';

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
                          mime: const ['image/jpeg', 'image/png'],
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

                            // Retrieve file data as Uint8List
                            final bytes = await controller.dropzoneController!
                                .getFileData(ev);

                            // Extract file metadata
                            final filename = await controller
                                .dropzoneController!
                                .getFilename(ev);
                            final mimeType = await controller
                                .dropzoneController!
                                .getFileMIME(ev);

                            final image = ImageModel(
                              url: '',
                              folder: '',
                              isMainImage: false,
                              uploadedBy: '',
                              filename: filename,
                              contentType: mimeType,
                              localImageToDisplay: Uint8List.fromList(bytes),
                            );
                            controller.selectedImagesToUpload.add(image);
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
                            .map((element) => TImageUploader(
                                  width: 90,
                                  height: 90,
                                  top: TSizes().sm / 2,
                                  right: TSizes().sm / 2,
                                  left: null,
                                  bottom: null,
                                  icon: Iconsax.trash,
                                  imageType: ImageType.memory,
                                  memoryImage: element.localImageToDisplay,
                                  onIconButtonPressed: () => controller
                                      .selectedImagesToUpload
                                      .remove(element),
                                ))
                            .toList(),
                      ),
                      SizedBox(height: TSizes().spaceBtwSections),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                            onPressed: () =>
                                controller.uploadImagesConfirmation(),
                            child: Text(TTexts.uploadImages.tr)),
                      )
                    ],
                  )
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
