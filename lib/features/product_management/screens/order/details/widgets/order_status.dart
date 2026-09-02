import 'package:cwt_ecommerce_admin_panel/data/repositories/order/api_order_repository.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/order/order_detail_controller.dart';

class OrderStatusWidget extends StatelessWidget {
  const OrderStatusWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrderDetailController.instance;

    // Mevcut order status değerleri (backend'inizde kullanılan string değerler)
    final List<String> orderStatuses = [
      'pending',
      'confirmed',
      'processing',
      'shipped',
      'delivered',
      'cancelled',
      'refunded',
    ];

    return TContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TTextWithIcon(text: TTexts.updateStatus.tr, icon: Iconsax.cloud_change),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _showOrderHistoryDialog(context, controller),
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Icon(Iconsax.clock, size: 18, color: Colors.grey[600]),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: TSizes().spaceBtwSections),
          Obx(
            () {
              if (controller.statusLoader.value) return const TShimmer(width: double.infinity, height: 55);
              return DropdownButtonFormField<String>(
                padding: const EdgeInsets.symmetric(vertical: 0),
                value: controller.selectedStatus.value.isEmpty ? 'pending' : controller.selectedStatus.value,
                style: Theme.of(context).textTheme.bodyLarge!.apply(color: Colors.black),
                dropdownColor: Colors.white,
                decoration: InputDecoration(
                  labelText: TTexts.updateStatus.tr,
                  prefixIcon: const Icon(Iconsax.status)
                ),
                onChanged: (String? newValue) {
                  if (newValue != null) controller.selectedStatus.value = newValue;
                },
                items: orderStatuses.map((String status) {
                  return DropdownMenuItem<String>(
                    value: status,
                    child: Text(_getLocalizedStatus(status)),
                  );
                }).toList(),
              );
            },
          ),
          SizedBox(height: TSizes().spaceBtwSections),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                print('🔘 Update button pressed');
                print('   Controller hash: ${controller.hashCode}');
                print('   Selected status: ${controller.selectedStatus.value}');
                controller.updateOrderStatus();
              },
              child: Text(TTexts.update.tr),
            ),
          ),
        ],
      ),
    );
  }

  // Status'u localized formata çevir
  String _getLocalizedStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return TTexts.statusPending.tr;
      case 'confirmed':
        return TTexts.statusConfirmed.tr;
      case 'processing':
        return TTexts.statusProcessing.tr;
      case 'shipped':
        return TTexts.statusShipped.tr;
      case 'delivered':
        return TTexts.statusDelivered.tr;
      case 'cancelled':
        return TTexts.statusCancelled.tr;
      case 'refunded':
        return TTexts.statusRefunded.tr;
      default:
        return status[0].toUpperCase() + status.substring(1);
    }
  }
  
  void _showOrderHistoryDialog(BuildContext context, OrderDetailController controller) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Iconsax.clock, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          TTexts.orderStatusHistory.tr,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(dialogContext).pop(),
                        child: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                
                // Content
                Flexible(
                  child: Obx(() {
                    if (controller.isLoadingHistoryInDetail.value) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (controller.orderHistoryDetailed.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Iconsax.info_circle, size: 48, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              TTexts.noHistoryAvailable.tr,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final currentStatus = controller.order.value.orderStatus ?? 'pending';

                    return ListView.separated(
                      padding: const EdgeInsets.all(24),
                      itemCount: controller.orderHistoryDetailed.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final history = controller.orderHistoryDetailed[index];
                        final isCurrent = history.newStatus.toLowerCase() == currentStatus.toLowerCase();

                        return _OrderHistoryItem(
                          history: history,
                          isLatest: isCurrent,
                        );
                      },
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}


class _OrderHistoryItem extends StatelessWidget {
  final OrderStatusHistoryDetailed history;
  final bool isLatest;

  const _OrderHistoryItem({
    required this.history,
    this.isLatest = false,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = TColors().primary;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLatest ? primaryColor.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLatest ? primaryColor.withOpacity(0.3) : Colors.grey[200]!,
          width: isLatest ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status change badge
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (history.oldStatus != null) ...[
                _StatusBadge(status: history.oldStatus!, isOld: true),
                const Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
              ],
              _StatusBadge(status: history.newStatus, isOld: false),
              if (isLatest)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    TTexts.current.tr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Changed by user info
          if (history.changedByUser != null) ...[
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: primaryColor.withOpacity(0.1),
                  child: Text(
                    history.changedByUser!.name.isNotEmpty 
                        ? history.changedByUser!.name[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        history.changedByUser!.fullName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        history.changedByUser!.email,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Note
          if (history.note != null && history.note!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Iconsax.note_1, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      history.note!,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Timestamp
          Row(
            children: [
              Icon(Iconsax.clock, size: 14, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text(
                THelperFunctions.getFormattedDate(history.createdAt),
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final bool isOld;

  const _StatusBadge({
    required this.status,
    required this.isOld,
  });

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor(status);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isOld ? Colors.grey[300] : color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isOld ? Colors.grey[400]! : color,
          width: 1,
        ),
      ),
      child: Text(
        _getLocalizedStatus(status),
        style: TextStyle(
          color: isOld ? Colors.grey[700] : color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'confirmed':
        return Colors.teal;
      case 'processing':
        return Colors.blue;
      case 'shipped':
        return Colors.purple;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'refunded':
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }

  String _getLocalizedStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return TTexts.statusPending.tr;
      case 'confirmed':
        return TTexts.statusConfirmed.tr;
      case 'processing':
        return TTexts.statusProcessing.tr;
      case 'shipped':
        return TTexts.statusShipped.tr;
      case 'delivered':
        return TTexts.statusDelivered.tr;
      case 'cancelled':
        return TTexts.statusCancelled.tr;
      case 'refunded':
        return TTexts.statusRefunded.tr;
      default:
        return status.isNotEmpty ? status[0].toUpperCase() + status.substring(1) : status;
    }
  }
}