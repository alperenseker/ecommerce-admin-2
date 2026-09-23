import 'package:cwt_ecommerce_admin_panel/features/role_management/controllers/role/role_controller.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/enums.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../routes/routes.dart';
import '../../../../../../utils/constants/image_strings.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/customer_controller.dart';
import '../../../../models/user_model.dart';

class CustomerTable extends StatelessWidget {
  const CustomerTable({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(CustomerController());
    final roleController = RoleController.instance;

    return Column(
      children: [
        /// "+ Müşteri oluştur" — panelden hızlı kayıt (şirket ya da bireysel).
        ///
        /// 🔴 `TTableHeader`'ın `actions`'ına konmadı: `showCreateButton: false`
        /// olduğunda başlığın `spaceBetween` satırında tek çocuk kalıyor ve
        /// araç çubuğunun tamamı SOLA yapışıyor — düğme orada "sağ üst"e
        /// düşmüyor. Bu yüzden kendi sağa hizalı satırında.
        ///
        /// 🔴 Rol kapısı **yok**, satırdaki "Düzenle" ile aynı gerekçe: bu bir
        /// yazma değil, forma **gitme**. Asıl yazma `auth/register` çağrısı ve
        /// onu sunucu denetliyor (kapalı kayıt tipinde 403 + mesaj). Yetkiyi
        /// burada ikinci kez uygulamak, sunucuda hakkı olan bir admine
        /// ekranda özelliği tümden görünmez yapma riskini taşıyordu.
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            onPressed: () => Get.toNamed(TRoutes.createCustomer),
            icon: const Icon(Icons.add),
            label: Text(TTexts.createCustomer.tr),
          ),
        ),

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
            // Faz 21 kararı: `users` tablosundaki hiçbir alanı `admin` yazamaz
            // (hepsi şirketler arası ortak veri). Hesap silme de superAdmin'de.
            // Rol asenkron geliyor, o yüzden Obx İÇİNDE okunuyor: sayfa
            // yenilenince superAdmin'in düğmeleri kaybolmasın.
            final canWrite = AppScopeController.instance.canWriteCustomerFields;
            return TDataTable(
              minWidth: 700,
              isLoading: controller.isLoading.value,
              sortAscending: controller.sortAscending.value,
              allItemsFetched: controller.allItemsFetched.value,
              sortColumnIndex: controller.sortColumnIndex.value,
              loadMoreButtonOnPressed: () => controller.fetchData(),
              columns: [
                DataColumn2(label: Text(TTexts.ser.tr), fixedWidth: 40),
                DataColumn2(
                  label: Text(TTexts.customer.tr),
                  onSort: (index, asc) => controller.sortByName(index, asc),
                  size: ColumnSize.L,
                ),
                DataColumn2(label: Text(TTexts.email.tr), size: ColumnSize.M),
                DataColumn2(
                  label: Text(TTexts.phoneNumber.tr),
                  size: ColumnSize.S,
                ),
                DataColumn2(label: Text(TTexts.orders.tr), size: ColumnSize.S),
                DataColumn2(label: Text(TTexts.points.tr), size: ColumnSize.S),
                DataColumn2(
                  label: Text(TTexts.registerDate.tr),
                  size: ColumnSize.S,
                ),
                DataColumn2(label: Text(TTexts.action.tr), fixedWidth: 100),
              ],
              rows: controller.filteredItems.asMap().entries.map((entry) {
                final index = entry.key;
                final attribute = entry.value;
                return buildDataRow(controller, roleController, canWrite, index, attribute, context);
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  DataRow buildDataRow(CustomerController controller, RoleController roleController,
      bool canWrite, int index, UserModel item, BuildContext context) {
    return DataRow(
      selected: controller.selectedRows[index],
      onSelectChanged: (value) => controller.selectedRows[index] = value ?? false,
      cells: [
        DataCell(Text('${index + 1}')),
        DataCell(
          Row(
            children: [
              TImage(
                backgroundColor: TColors().lightBackground,
                imageType: item.profilePicture.isNotEmpty ? ImageType.network : ImageType.asset,
                image: item.profilePicture.isNotEmpty ? item.profilePicture : TImages.user,
              ),
              SizedBox(width: TSizes().sm),
              Expanded(
                child: Text(
                  maxLines: 2,
                  item.fullName,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge!.apply(color: TColors().primary),
                ),
              ),
            ],
          ),
        ),
        DataCell(Text(item.email, style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text(item.phoneNumber, style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(CircleAvatar(child: Text(item.orderCount.toString(), style: Theme.of(context).textTheme.bodyLarge))),
        DataCell(CircleAvatar(child: Text(item.points.toString(), style: Theme.of(context).textTheme.bodyLarge))),
        DataCell(Text(item.formattedDate)),
        DataCell(
          TTableActionButtons(
            onDeletePressed: () => controller.confirmAndDeleteItem(item),
            // "Düzenle" burada müşteri **detayını açıyor** — silme gibi bir
            // yazma değil, o yüzden herkese açık kalıyor. Detaydaki alanların
            // salt okunurluğu kendi kartlarında.
            onEditPressed: () => Get.toNamed(TRoutes.customerDetails, arguments: item, parameters: {'id': item.id}),
            delete: canWrite &&
                roleController.checkUserPermission(Permission.deleteUsers),
            edit: roleController.checkUserPermission(Permission.updateUsers),
          ),
        ),
      ],
    );
  }
}
