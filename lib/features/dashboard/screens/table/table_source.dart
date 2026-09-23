import 'package:data_table_2/data_table_2.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/currency.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../routes/routes.dart';
import '../../../product_management/controllers/order/order_controller.dart';

class OrderRows extends DataTableSource {
  final controller = OrderController.instance;

  @override
  DataRow? getRow(int index) {
    final order = controller.filteredItems[index];
    return DataRow2(
      onTap: () => Get.toNamed(TRoutes.orderDetails, arguments: order),
      selected: controller.selectedRows[index],
      onSelectChanged: (value) => controller.selectedRows[index] = value ?? false,
      cells: [
        DataCell(
          Text(
            order.displayNumber,
            style: Theme.of(Get.context!).textTheme.bodyLarge!.apply(color: TColors().primary),
          ),
        ),
        DataCell(Text(order.createdAt as String)),
        DataCell(Text(TTexts.itemsCount.trParams({'count': '${order.items.length}'}))),
        DataCell(
          TContainer(
            padding: EdgeInsets.symmetric(vertical: TSizes().xs, horizontal: TSizes().md),
            backgroundColor: THelperFunctions.getOrderStatusColor(order.orderStatus as OrderStatus).withValues(alpha: 0.1),
            child: Text(
              "Order Status",
              style: TextStyle(color: THelperFunctions.getOrderStatusColor(order.orderStatus as OrderStatus)),
            ),
          ),
        ),
        DataCell(Text(AppCurrency.format(order.totalAmount))),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => controller.filteredItems.length;

  @override
  int get selectedRowCount => controller.selectedRows.where((selected) => selected).length;
}
