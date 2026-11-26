import 'package:data_table_2/data_table_2.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/currency.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../../../routes/routes.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/customer_detail_controller.dart';

class CustomerOrdersRows extends DataTableSource {
  final controller = CustomerDetailController.instance;
  final scope = AppScopeController.instance;

  @override
  DataRow? getRow(int index) {
    final order = controller.filteredCustomerOrders[index];
    return DataRow2(
      onTap: () => Get.toNamed(TRoutes.orderDetails, arguments: order),
      selected: controller.selectedRows[index],
      cells: [
        // GUID 36 karakter: dar sütunda üç satıra bölünüp alttaki satırın
        // üstüne biniyordu. Okunur numara tek satır, tamamı ipucunda.
        DataCell(
          Tooltip(
            message: order.displayNumber,
            child: Text(
              order.displayNumber,
              style: Theme.of(Get.context!).textTheme.bodyLarge!.apply(color: TColors().primary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (scope.showsMultipleSources)
          DataCell(
            scope.sourceChip(
              order.erpSourceId ?? order.erpSourceCode,
              compact: true,
              fallback: TTexts.orderLegacyNoCompany.tr,
            ),
          ),
        DataCell(Text(TFormatter.formatDateAndTime(order.createdAt))), 
        DataCell(Text(TTexts.itemsCount.trParams({'count': '${order.items.length}'}))),
        DataCell(
          TContainer(
            radius: TSizes().cardRadiusSm,
            padding: EdgeInsets.symmetric(vertical: TSizes().sm, horizontal: TSizes().md),
            backgroundColor: THelperFunctions.getOrderStatusColor(_stringToOrderStatus(order.orderStatus ?? 'pending')).withValues(alpha: 0.1),
            child: Text(
              (order.orderStatus ?? 'pending')[0].toUpperCase() + (order.orderStatus ?? 'pending').substring(1).toLowerCase(),
              style: TextStyle(color: THelperFunctions.getOrderStatusColor(_stringToOrderStatus(order.orderStatus ?? 'pending'))),
            ),
          ),
        ),
        DataCell(Text(AppCurrency.format(order.totalAmount))),
      ],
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

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => controller.filteredCustomerOrders.length;

  @override
  int get selectedRowCount => controller.selectedRows.where((selected) => selected).length;
}
