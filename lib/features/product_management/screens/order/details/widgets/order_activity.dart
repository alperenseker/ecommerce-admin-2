import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';
import 'package:intl/intl.dart';

import '../../../../../../routes/routes.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/order/order_detail_controller.dart';

class OrderActivityWidget extends StatelessWidget {
  const OrderActivityWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrderDetailController.instance;

    return TContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TTextWithIcon(text: TTexts.orderActivity.tr, icon: Iconsax.activity),
          SizedBox(height: TSizes().spaceBtwItems),
          Obx(() {
            // Loading state
            if (controller.isLoadingHistory.value) {
              return Center(
                child: CircularProgressIndicator(),
              );
            }

            // Empty state
            if (controller.orderHistory.isEmpty) {
              return Center(
                child: Text(
                  'No activity found',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: controller.orderHistory.length,
              separatorBuilder: (_, __) => SizedBox(height: TSizes().spaceBtwItems),
              itemBuilder: (_, index) {
                final activity = controller.orderHistory[index];
                return TContainer(
                  backgroundColor: TColors().lightBackground,
                  onTap: () => Get.toNamed(TRoutes.customerDetails, parameters: {'id': controller.order.value.userId}),
                  child: Row(
                    children: [
                      const Icon(Iconsax.arrow_down),
                      SizedBox(width: TSizes().spaceBtwItems / 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activity.newStatus.toUpperCase(),
                              style: Theme.of(context).textTheme.titleLarge,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1
                            ),
                            if (activity.oldStatus != null)
                              Text(
                                'Changed from ${activity.oldStatus?.toUpperCase()}',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            if (activity.note != null && activity.note!.isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(top: TSizes().spaceBtwItems / 2),
                                child: Text(
                                  activity.note!,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2
                                ),
                              ),
                            SizedBox(height: TSizes().spaceBtwItems),
                            Text(
                              '${TTexts.activityPerformedBy.tr} ${activity.changedBy ?? 'System'}, on ${DateFormat('dd MMM yyyy, HH:mm').format(activity.createdAt)}.',
                              maxLines: 3,
                              style: Theme.of(context).textTheme.labelMedium,
                            )
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }
}