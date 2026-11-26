import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/customer_detail_controller.dart';
import 'table_source.dart';

class CustomerOrderTable extends StatelessWidget {
  const CustomerOrderTable({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CustomerDetailController.instance;
    final scope = AppScopeController.instance;
    return Obx(
      () {
        // Customers & Selected Rows are Hidden => Just to update the UI => Obx => [ProductRows]
        Visibility(visible: false, child: Text(controller.filteredCustomerOrders.length.toString()));
        Visibility(visible: false, child: Text(controller.selectedRows.length.toString()));

        // Table
        // Bu genişliğin altında sütunlar sıkışmaz, tablo yana kayar.
        return TPaginatedDataTable(
          minWidth: 650,
          tableHeight: 640,
          dataRowHeight: kMinInteractiveDimension,
          sortAscending: controller.sortAscending.value,
          sortColumnIndex: controller.sortColumnIndex.value,
          columns: [
            // Ana sipariş listesindeki gibi okunur sipariş numarası (yoksa ID).
            DataColumn2(
              label: Text(TTexts.orderNumberLabel.tr),
              size: ColumnSize.L,
              onSort: (columnIndex, ascending) => controller.sortById(columnIndex, ascending),
            ),
            // Şirket kolonu: liste zaten kapsamla geliyor (Faz 18), bu yalnız
            // birden çok şirket görenin hangi siparişin kimden olduğunu
            // ayırt etmesi için.
            if (scope.showsMultipleSources)
              DataColumn2(label: Text(TTexts.scopeCompany.tr), fixedWidth: 110),
            DataColumn2(label: Text(TTexts.date.tr)),
            DataColumn2(label: Text(TTexts.items.tr)),
            DataColumn2(label: Text(TTexts.status.tr), fixedWidth: TDeviceUtils.isMobileScreen(context) ? 100 : null),
            DataColumn2(label: Text(TTexts.amount.tr), numeric: true, size: ColumnSize.M),
          ],
          source: CustomerOrdersRows(),
        );
      },
    );
  }
}
