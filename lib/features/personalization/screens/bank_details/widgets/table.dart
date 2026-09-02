import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../../routes/routes.dart';
import '../../../controllers/bank_details/bank_details_controller.dart';
import '../../../models/bank_details_model.dart';

/// Bank requisites (BankDetails) section shown on the App Settings screen.
///
/// 🔴 Faz 30/31 — banka hesabı artık **şirkete ait**: her şirketin admini
/// kendi satırını ekler/düzenler, komşusununkini listede bile görmez (kapsam
/// sunucuda, `AdminScopeSql.Filter`). Bu, K29.6'nın ("ortak kaynağı yalnız
/// superAdmin yazar") açıkça yazılmış istisnasıdır.
///
/// ℹ️ **Kopya satırlar için rozet/uyarı YOK** (K29.4-b). Foral ve Stark
/// adminleri Fores'un IBAN'ını taşıyan dolu bir liste görecek; bu **beklenen
/// ve kabul edilmiş** durumdur — üç şirket aynı holdingin fabrikaları,
/// kullanıcı satırları canlıya geçerken kendisi düzelttirecek. Ekranı
/// "bu bilgi kopyalanmış" diye işaretlemeyin, bilerek çıkarıldı.
class BankDetailsTable extends StatelessWidget {
  const BankDetailsTable({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(BankDetailsController());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// Heading
        TTextWithIcon(text: TTexts.bankDetails.tr, icon: Iconsax.bank),
        SizedBox(height: TSizes().spaceBtwItems),

        // Faz 31-EK — silme ucu eklendi, ama gündelik yol PASİFLEŞTİRMEDİR.
        // Bu satır kartın en üstünde duruyor ki kimse "gizlemek" isterken
        // geri alınamaz olanı seçmesin.
        _hint(context, TTexts.bankDetailsDeleteVsDeactivate.tr),
        SizedBox(height: TSizes().spaceBtwItems),

        /// Table Header
        // Rol asenkron geldiği için Obx ile sarıldı.
        Obx(
          () => TTableHeader(
            buttonText: TTexts.bankDetailsAdd.tr,
            searchController: controller.searchTextController,
            onCreatePressed: () => Get.toNamed(TRoutes.createBankDetails),
            onSearchChanged: (value) => controller.searchQuery(value),
            showCreateButton: AppScopeController.instance.canWriteBankDetails,
          ),
        ),
        SizedBox(height: TSizes().spaceBtwSections),

        /// Table
        Obx(
          () {
            return TDataTable(
              minWidth: 1250,
              isLoading: controller.isLoading.value,
              sortAscending: controller.sortAscending.value,
              allItemsFetched: controller.allItemsFetched.value,
              sortColumnIndex: controller.sortColumnIndex.value,
              loadMoreButtonOnPressed: () => controller.fetchData(),
              columns: [
                DataColumn2(label: Text(TTexts.ser.tr), fixedWidth: 40),
                // Faz 31 — hesabın sahibi şirket. Adminde tek değer görünür
                // (kendi şirketi); superAdmin üç şirketin satırlarını da görür.
                DataColumn2(label: Text(TTexts.bankDetailsCompany.tr), fixedWidth: 150),
                DataColumn2(label: Text('Bank'), onSort: (index, asc) => controller.sortByName(index, asc)),
                DataColumn2(label: Text('Currency'), fixedWidth: 90),
                DataColumn2(label: Text('IBAN')),
                DataColumn2(label: Text('Beneficiary')),
                DataColumn2(label: Text('BIN'), size: ColumnSize.S),
                DataColumn2(label: Text('BIK'), size: ColumnSize.S),
                DataColumn2(label: Text('KBE'), fixedWidth: 60),
                DataColumn2(label: Text('Sort'), fixedWidth: 60),
                DataColumn2(label: Text(TTexts.isActive.tr), fixedWidth: 100),
                DataColumn2(label: Text(TTexts.action.tr), fixedWidth: 100),
              ],
              rows: controller.filteredItems.asMap().entries.map((entry) {
                final index = entry.key;
                final bankDetails = entry.value;
                return buildDataRow(controller, index, bankDetails, context);
              }).toList(),
            );
          },
        ),

        /// Boş liste durumu.
        ///
        /// Faz 30 SQL'i her şirkete satır kopyaladığı için teoride artık
        /// oluşmuyor; **yeni bir şirket bağlandığında** oluşur ve o şirketin
        /// müşterisi ödeme bilgisi göremez. Arama kutusu doluyken
        /// gösterilmiyor: orada boşluk "eşleşme yok" demek, "hesap yok" değil.
        Obx(() {
          final empty = !controller.isLoading.value &&
              controller.filteredItems.isEmpty &&
              controller.searchTextController.text.trim().isEmpty;
          if (!empty) return const SizedBox.shrink();

          return Padding(
            padding: EdgeInsets.only(top: TSizes().spaceBtwItems),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Iconsax.warning_2, size: 16, color: Colors.orange.shade800),
                SizedBox(width: TSizes().spaceBtwItems / 2),
                Expanded(
                  child: Text(
                    TTexts.bankDetailsEmpty.tr,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall!
                        .apply(color: Colors.orange.shade800),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  DataRow buildDataRow(BankDetailsController controller, int index, BankDetailsModel item, BuildContext context) {
    return DataRow(
      selected: controller.selectedRows[index],
      onSelectChanged: (value) => controller.selectedRows[index] = value ?? false,
      cells: [
        DataCell(Text('${index + 1}')),
        DataCell(_companyChip(item)),
        DataCell(Text(item.bankNameWithoutCurrency,
            style: Theme.of(context).textTheme.titleLarge!.apply(color: TColors().primary))),
        DataCell(Chip(label: Text(item.currencyCode.isEmpty ? '-' : item.currencyCode))),
        DataCell(Text(item.iban, style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text(item.beneficiaryName, style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text(item.bin, style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text(item.bik, style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text(item.kbe, style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text(item.sortOrder.toString(), style: Theme.of(context).textTheme.bodyLarge)),
        // Aktiflik anahtarı — müşteriden GİZLEMENİN yolu bu. Silme ayrı bir
        // iş ve geri alınamaz (Faz 31-EK).
        DataCell(
          Obx(
            () => TAnimatedToggleSwitch(
              current: item.isActive,
              loading: controller.statusToggleSwitchLoaders[index],
              onChanged: (value) async => controller.statusToggleSwitch(index: index, toggle: value, item: item),
            ),
          ),
        ),
        DataCell(
          // Faz 31-EK — silme açıldı. Onay penceresi taban sınıftan
          // (`confirmAndDeleteItem`) geliyor; kapsam kapısı sunucuda.
          TTableActionButtons(
            delete: AppScopeController.instance.canWriteBankDetails,
            edit: AppScopeController.instance.canWriteBankDetails,
            onEditPressed: () => Get.toNamed(TRoutes.editBankDetails, arguments: item, parameters: {'id': item.id}),
            onDeletePressed: () => controller.confirmAndDeleteItem(item),
          ),
        ),
      ],
    );
  }

  /// Kartın üstündeki açıklama satırı — "Genel ayarlar" kartındaki
  /// `_hint` deseninin aynısı.
  Widget _hint(BuildContext context, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Iconsax.info_circle, size: 16, color: TColors().darkGrey),
        SizedBox(width: TSizes().spaceBtwItems / 2),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall!.apply(color: TColors().darkGrey),
          ),
        ),
      ],
    );
  }

  /// Şirket rozeti.
  ///
  /// Şirketsiz satırı yalnız `superAdmin` görebiliyor (API müşteriye ve
  /// `admin`'e vermiyor) — görünmez bir kuyu olmasın diye açıkça
  /// "şirketsiz" olarak işaretleniyor.
  ///
  /// Kapsam listesinde çözülemeyen bir şirket (pasife alınmış ya da adminin
  /// kapsamı dışında kalmış) için yanıttaki ad kullanılıyor; ham kimlik
  /// gösterilmiyor.
  Widget _companyChip(BankDetailsModel item) {
    final scope = AppScopeController.instance;
    final id = item.erpSourceId;

    if (id == null || id.isEmpty) {
      return scope.sourceChip(null, compact: true, fallback: TTexts.bankDetailsNoCompany.tr);
    }
    if (scope.sourceOf(id) != null) {
      return scope.sourceChip(id, compact: true);
    }
    return scope.sourceChip(
      null,
      compact: true,
      fallback: item.erpSourceName ?? item.erpSourceCode ?? TTexts.bankDetailsNoCompany.tr,
    );
  }
}
