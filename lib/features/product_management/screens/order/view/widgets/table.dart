import 'package:cwt_ecommerce_admin_panel/features/role_management/controllers/role/role_controller.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/enums.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';
import 'package:intl/intl.dart';

import '../../../../../../routes/routes.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/order/order_controller.dart';
import '../../../../models/order_model.dart';

class OrderTable extends StatelessWidget {
  const OrderTable({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(OrderController());
    final roleController = RoleController.instance;
    final scope = AppScopeController.instance;

    return Column(
      children: [
        /// Table Header
        TTableHeader(
          showCreateButton: false,
          searchController: controller.searchTextController,
          onSearchChanged: (value) => controller.searchQuery(value),
          actions: [
            Obx(
              () => IconButton(
                tooltip: 'Refresh',
                onPressed: controller.isLoading.value ? null : () => controller.refreshData(),
                icon: controller.isLoading.value
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ),
          ],
        ),
        SizedBox(height: TSizes().spaceBtwSections),

        /// Table
        Obx(
          () {
            // Faz 22 — şirket kolonu yalnız birden çok şirket görene gösterilir
            // (tek şirketli adminde her satırda aynı değer yazardı).
            final showCompanyColumn = scope.isSuperAdmin || scope.sources.length > 1;

            return TDataTable(
              minWidth: showCompanyColumn ? 850 : 700,
              isLoading: controller.isLoading.value,
              sortAscending: controller.sortAscending.value,
              allItemsFetched: controller.allItemsFetched.value,
              sortColumnIndex: controller.sortColumnIndex.value,
              loadMoreButtonOnPressed: () => controller.fetchData(),
              emptyWidget: _emptyState(context, scope),
              columns: [
                DataColumn2(label: Text(TTexts.ser.tr), fixedWidth: 40),
                DataColumn2(
                  label: Text(TTexts.orderNumberLabel.tr),
                  onSort: (index, asc) => controller.sortByName(index, asc),
                  // Numara artık ORD-20260825-00001-1 biçiminde; grup rozeti de
                  // altına giriyor, bu yüzden kolon genişletildi.
                  size: ColumnSize.L,
                ),
                if (showCompanyColumn)
                  DataColumn2(label: Text(TTexts.scopeCompany.tr), size: ColumnSize.S),
                DataColumn2(label: Text(TTexts.customer.tr), size: ColumnSize.M),
                DataColumn2(label: Text(TTexts.items.tr), size: ColumnSize.S),
                DataColumn2(
                  label: Text(TTexts.orderStatus.tr),
                  size: ColumnSize.S,
                ),
                DataColumn2(
                  label: Text(TTexts.paymentStatus.tr),
                  size: ColumnSize.S,
                ),
                DataColumn2(label: Text(TTexts.amount.tr), size: ColumnSize.S),
                DataColumn2(label: Text(TTexts.date.tr), size: ColumnSize.S),
                DataColumn2(label: Text(TTexts.action.tr), fixedWidth: 100),
              ],
              rows: controller.filteredItems.asMap().entries.map((entry) {
                final index = entry.key;
                final order = entry.value;
                return buildDataRow(controller, roleController, scope,
                    showCompanyColumn, index, order, context);
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  DataRow buildDataRow(
      OrderController controller,
      RoleController roleController,
      AppScopeController scope,
      bool showCompanyColumn,
      int index,
      OrderModel item,
      BuildContext context) {
    return DataRow(
      selected: controller.selectedRows[index],
      onSelectChanged: (value) => controller.selectedRows[index] = value ?? false,
      cells: [
        DataCell(Text('${index + 1}')),
        DataCell(
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.displayNumber,
                style: Theme.of(context).textTheme.titleLarge!.apply(color: TColors().primary),
                overflow: TextOverflow.ellipsis,
              ),
              // Grup rozeti YALNIZ superAdmin'e: normal admin kardeş
              // siparişlerin varlığını bile görmemeli (izolasyon matrisi).
              if (scope.isSuperAdmin && item.isPartOfMultiOrderGroup)
                Text(
                  TTexts.orderGroupBadge.trParams({
                    'number': item.groupNumber ?? '',
                    'count': '${item.groupOrderCount}',
                  }),
                  style: Theme.of(context).textTheme.labelMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        if (showCompanyColumn)
          DataCell(scope.sourceChip(
            item.erpSourceId ?? item.erpSourceCode,
            compact: true,
            fallback: TTexts.orderLegacyNoCompany.tr,
          )),
        DataCell(
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.userId, style: Theme.of(context).textTheme.bodyLarge),
              Text(item.customerNote.toString(), style: Theme.of(context).textTheme.labelMedium, maxLines: 1),
            ],
          ),
        ),
        DataCell(CircleAvatar(child: Text(item.items.length.toString()))),
        // DataCell(
        //   GestureDetector(
        //     onTap: () => Get.toNamed(TRoutes.editRetailer, parameters: {'id': item.retailerId}),
        //     child: Column(
        //       mainAxisSize: MainAxisSize.min,
        //       crossAxisAlignment: CrossAxisAlignment.start,
        //       children: [
        //         Text(item.retailerName ?? '', style: Theme.of(context).textTheme.bodyLarge),
        //         Text(item.retailerEmail ?? '', style: Theme.of(context).textTheme.labelMedium, maxLines: 1),
        //       ],
        //     ),
        //   ),
        // ),
        DataCell(
          TContainer(
            backgroundColor: THelperFunctions.getOrderStatusColor(
              _stringToOrderStatus(item.orderStatus ?? 'pending')
              ).withValues(alpha: 0.1),
            padding: EdgeInsets.symmetric(vertical: TSizes().sm / 2, horizontal: TSizes().sm),
            child: Text(
              (item.orderStatus ?? 'pending')[0].toUpperCase() + 
              (item.orderStatus ?? 'pending').substring(1),
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge!
                  .apply(color: THelperFunctions.getOrderStatusColor(
                    _stringToOrderStatus(item.orderStatus ?? 'pending'))),
            ),
          ),
        ),
        DataCell(
          TContainer(
            backgroundColor: THelperFunctions.getPaymentStatusColor(
              _stringToPaymentStatus(item.paymentStatus ?? 'pending')
              ).withValues(alpha: 0.1),
            padding: EdgeInsets.symmetric(vertical: TSizes().sm / 2, horizontal: TSizes().sm),
            child: Text(
              (item.paymentStatus ?? 'pending').toUpperCase(),
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge!
                  .apply(color: THelperFunctions.getPaymentStatusColor(
                    _stringToPaymentStatus(item.paymentStatus ?? 'pending'))),
            ),
          ),
        ),
        DataCell(Text(item.totalAmount.toStringAsFixed(1), style: Theme.of(context).textTheme.titleLarge)),
        DataCell(Text(
          DateFormat('dd/MM/yyyy HH:mm').format(item.createdAt)
        )),
        DataCell(
          TTableActionButtons(
            view: roleController.checkUserPermission(Permission.viewOrders),
            edit: false,
            delete: roleController.checkUserPermission(Permission.deleteOrders),
            onDeletePressed: () => controller.confirmAndDeleteItem(item),
            onViewPressed: () => Get.toNamed(TRoutes.orderDetails, arguments: item, parameters: {'id': item.orderId}),
          ),
        ),
      ],
    );
  }


  /// Faz 22 — boş listenin sebebi ayrıştırılıyor: ataması olmayan admin için
  /// bu bir hata değil, kararın (K4) sonucudur ve öyle yazılıyor.
  Widget _emptyState(BuildContext context, AppScopeController scope) {
    final message = scope.hasNoAssignment
        ? TTexts.scopeNoAssignment.tr
        : TTexts.scopeNoOrdersInScope.tr;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              scope.hasNoAssignment ? Icons.warning_amber_rounded : Icons.inbox_outlined,
              size: 40,
              color: scope.hasNoAssignment ? Colors.orange.shade700 : Colors.grey,
            ),
            SizedBox(height: TSizes().spaceBtwItems),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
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

  PaymentStatus _stringToPaymentStatus(String status) {
    switch (status.toLowerCase()) {
      case 'unpaid':
        return PaymentStatus.unpaid;
      case 'paid':
        return PaymentStatus.paid;
      case 'refunded':
        return PaymentStatus.refunded;
      case 'pendingRefund':
        return PaymentStatus.pendingRefund;
      case 'failed':
        return PaymentStatus.failed;
      default:
        return PaymentStatus.unpaid;
    }
  }
}
