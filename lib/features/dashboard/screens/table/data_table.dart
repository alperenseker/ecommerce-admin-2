import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../routes/routes.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../../product_management/controllers/order/order_controller.dart';

class DashboardOrderTable extends StatelessWidget {
  const DashboardOrderTable({super.key});

  String _fmtAmount(double amount) =>
      NumberFormat('#,##0.##', 'ru').format(amount);

  @override
  Widget build(BuildContext context) {
    final controller = OrderController.instance;
    return Obx(
      () {
        // Trigger rebuild on list or selection changes
        Visibility(visible: false, child: Text(controller.filteredItems.length.toString()));
        Visibility(visible: false, child: Text(controller.selectedRows.length.toString()));

        return TDataTable(
          minWidth: 500,
          tableHeight: 315,
          dataRowHeight: TSizes().xl * 1.2,
          sortAscending: controller.sortAscending.value,
          sortColumnIndex: controller.sortColumnIndex.value,
          hideLoadMore: true,
          columns: [
            // Kullanıcının gördüğü sipariş numarası (ORD-...); sunucu UUID'si
            // (orderId) admin'e gösterilmez — detay sayfasıyla aynı alan.
            DataColumn2(
              label: Text(TTexts.orderNumberLabel.tr),
              onSort: (columnIndex, ascending) =>
                  controller.sortByName(columnIndex, ascending),
            ),
            DataColumn2(label: Text(TTexts.date.tr)),
            DataColumn2(label: Text(TTexts.items.tr)),
            DataColumn2(
              label: Text(TTexts.status.tr),
              fixedWidth: TDeviceUtils.isMobileScreen(context) ? 120 : null,
            ),
            DataColumn2(label: Text(TTexts.amount.tr)),
          ],
          rows: controller.filteredItems.take(5).map((order) {
            final status = _stringToOrderStatus(order.orderStatus ?? 'pending');
            return DataRow2(
              onTap: () => Get.toNamed(TRoutes.orderDetails, arguments: order),
              cells: [
                DataCell(
                  Text(
                    order.displayNumber,
                    style: Theme.of(Get.context!)
                        .textTheme
                        .bodyLarge!
                        .apply(color: TColors().primary),
                  ),
                ),
                DataCell(Text(
                  DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt),
                )),
                DataCell(Text('${order.items.length} ${TTexts.items.tr}')),
                DataCell(
                  TContainer(
                    padding: EdgeInsets.symmetric(
                      vertical: TSizes().xs,
                      horizontal: TSizes().md,
                    ),
                    backgroundColor: THelperFunctions.getOrderStatusColor(status)
                        .withValues(alpha: 0.1),
                    child: Text(
                      order.orderStatus ?? 'pending',
                      style: TextStyle(
                        color: THelperFunctions.getOrderStatusColor(status),
                      ),
                    ),
                  ),
                ),
                DataCell(Text(_fmtAmount(order.totalAmount))),
              ],
            );
          }).toList(),
        );
      },
    );
  }

  OrderStatus _stringToOrderStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return OrderStatus.pending;
      case 'processing':
        return OrderStatus.processing;
      case 'shipped':
        return OrderStatus.shipped;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.canceled;
      case 'returned':
        return OrderStatus.returned;
      case 'refunded':
        return OrderStatus.refunded;
      default:
        return OrderStatus.pending;
    }
  }
}
