import 'package:flutter/material.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/currency.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/image_strings.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/customer_detail_controller.dart';

/// Müşterinin kimlik ve özet bilgileri.
///
/// **Eski "Customer Settings" kartı buraya katlandı.** O kart, alanları şirket
/// başına taşındıkça boşaldı ve geriye üç "başka yere taşındı" notu + iki
/// gerçek alan kaldı; ekranda ayrı bir kart hak etmiyordu. Şirket başına
/// ayarlanan her şey (fiyat listesi · kredi · stoksuz sipariş · minimum tutar)
/// tek bir kartta: `CustomerCompanySettings`.
///
/// Buraya taşınan iki alan `user_settings` tablosundan geliyor ve **yalnız
/// `superAdmin`** yazabiliyor (Faz 21 kilidi):
///  * `isActive` — 🔴 süs değil: pasif hesap, şirket başına verilmiş stoksuz
///    sipariş yetkisini **hiçbir şirkette** kullanamaz (sunucu kapısı,
///    `UserCompanySettingsLookup.AccountDisabled`).
///  * `adminNotes` — serbest metin.
class CustomerInfo extends StatelessWidget {
  const CustomerInfo({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final controller = CustomerDetailController.instance;
    return TContainer(
      padding: EdgeInsets.all(TSizes().defaultSpace),
      child: Obx(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Rol asenkron geliyor, bu yüzden Obx içinde okunuyor.
            Builder(builder: (_) {
              final canWrite = AppScopeController.instance.canWriteCustomerFields;

              return Row(
                children: [
                  Expanded(
                    child: TTextWithIcon(
                      text: TTexts.customerInformation.tr,
                      icon: Iconsax.information,
                    ),
                  ),
                  if (canWrite)
                    IconButton(
                      icon: const Icon(Iconsax.edit),
                      tooltip: TTexts.edit.tr,
                      onPressed: () => _showEditSettingsDialog(context, controller),
                    )
                  else
                    // `admin` için sebebi yazılı bir kilit: hesap durumu ve
                    // admin notu şirketler arası ORTAK, yalnız superAdmin yazar.
                    Tooltip(
                      message: TTexts.customerSharedFieldsNote.tr,
                      child: Icon(Iconsax.lock, size: 16, color: TColors().darkGrey),
                    ),
                ],
              );
            }),
            SizedBox(height: TSizes().spaceBtwSections),

            // Personal Info Card
            Row(
              children: [
                TImage(
                  padding: 0,
                  backgroundColor: TColors().lightBackground,
                  image: controller.customer.value.profilePicture.isNotEmpty ? controller.customer.value.profilePicture : TImages.user,
                  imageType: controller.customer.value.profilePicture.isNotEmpty ? ImageType.network : ImageType.asset,
                ),
                SizedBox(width: TSizes().spaceBtwItems),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Uzun firma adı tek satırda kesilmesin ("ТОО "ROYAL PROF" ДЕ…").
                      Text(controller.customer.value.fullName,
                          style: Theme.of(context).textTheme.titleLarge, overflow: TextOverflow.ellipsis, maxLines: 2),
                      Text(controller.customer.value.email, overflow: TextOverflow.ellipsis, maxLines: 2),
                    ],
                  ),
                )
              ],
            ),
            SizedBox(height: TSizes().spaceBtwSections),

            // Meta Data
            Row(
              children: [
                SizedBox(width: 120, child: Text(TTexts.emailVerified.tr)),
                SizedBox(width: TSizes().spaceBtwItems / 2),
                Expanded(
                  child: TContainer(
                    padding: EdgeInsets.symmetric(vertical: TSizes().sm, horizontal: TSizes().md),
                    backgroundColor:
                        controller.customer.value.isEmailVerified ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2),
                    child: Text(
                      controller.customer.value.isEmailVerified ? TTexts.verified.tr : TTexts.notVerified.tr,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium!
                          .apply(color: controller.customer.value.isEmailVerified ? Colors.green : Colors.red),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: TSizes().spaceBtwItems),
            Row(
              children: [
                SizedBox(width: 120, child: Text(TTexts.verificationStatus.tr)),
                SizedBox(width: TSizes().spaceBtwItems / 2),
                Expanded(
                  child: TContainer(
                    padding: EdgeInsets.symmetric(vertical: TSizes().sm, horizontal: TSizes().md),
                    backgroundColor:
                        THelperFunctions.getVerificationStatusColor(controller.customer.value.verificationStatus).withValues(alpha: 0.2),
                    child: Text(
                      controller.customer.value.verificationStatus.name[0].toUpperCase() +
                          controller.customer.value.verificationStatus.name.substring(1),
                      style: Theme.of(context).textTheme.titleMedium!.apply(
                            color: THelperFunctions.getVerificationStatusColor(controller.customer.value.verificationStatus),
                          ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // Divider
            Divider(),
            SizedBox(height: TSizes().spaceBtwItems),

            // Additional Details
            Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(TTexts.lastOrder.tr, style: Theme.of(context).textTheme.titleLarge),
                      if (controller.allCustomerOrders.isNotEmpty) Text(TFormatter.formatDateAndTime(controller.allCustomerOrders.first.createdAt)),
                      if (controller.allCustomerOrders.isEmpty)  Text(TTexts.noOrdersYet.tr),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(TTexts.averageOrderValue.tr, style: Theme.of(context).textTheme.titleLarge),
                      if (controller.allCustomerOrders.isNotEmpty)
                        Text(
                            AppCurrency.format(controller.allCustomerOrders.fold<double>(0, (prev, o) => prev + o.totalAmount) / controller.allCustomerOrders.length)),
                      if (controller.allCustomerOrders.isEmpty)  Text(TTexts.noOrdersYet.tr),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // Additional Details Cont.
            Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(TTexts.registered.tr, style: Theme.of(context).textTheme.titleLarge),
                      Text(controller.customer.value.formattedDate),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(TTexts.phoneNumber.tr, style: Theme.of(context).textTheme.titleLarge),
                      Text(controller.customer.value.formattedPhoneNo),
                    ],
                  ),
                ),
              ],
            ),

            // ── Eski "Customer Settings" kartından taşınan iki alan ──────
            // user_settings'ten geliyor ve AYRI yükleniyor (getCustomerSettings),
            // bu yüzden kendi yükleniyor durumu var: kartın geri kalanı hazır
            // olduğu hâlde bu iki satır beklenebilir.
            SizedBox(height: TSizes().spaceBtwItems),
            Divider(),
            SizedBox(height: TSizes().spaceBtwItems),

            if (controller.settingsLoading.value)
              TShimmer(width: 200, height: 20)
            else ...[
              Row(
                children: [
                  SizedBox(width: 120, child: Text(TTexts.active.tr)),
                  SizedBox(width: TSizes().spaceBtwItems / 2),
                  Expanded(
                    child: TContainer(
                      padding: EdgeInsets.symmetric(
                          vertical: TSizes().sm, horizontal: TSizes().md),
                      backgroundColor: (controller.customerSettings.value.isActive
                              ? Colors.green
                              : Colors.red)
                          .withValues(alpha: 0.2),
                      child: Text(
                        controller.customerSettings.value.isActive
                            ? TTexts.enabled.tr
                            : TTexts.disabled.tr,
                        style: Theme.of(context).textTheme.titleMedium!.apply(
                              color: controller.customerSettings.value.isActive
                                  ? Colors.green
                                  : Colors.red,
                            ),
                      ),
                    ),
                  ),
                ],
              ),

              // Pasif hesabın bedeli görünür olsun: sunucu, şirket başına
              // verilmiş stoksuz sipariş yetkisini pasif hesapta uygulamıyor.
              if (!controller.customerSettings.value.isActive) ...[
                SizedBox(height: TSizes().spaceBtwItems / 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Iconsax.info_circle, size: 16, color: TColors().darkGrey),
                    SizedBox(width: TSizes().spaceBtwItems / 2),
                    Expanded(
                      child: Text(
                        TTexts.inactiveAccountNote.tr,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall!
                            .apply(color: TColors().darkGrey),
                      ),
                    ),
                  ],
                ),
              ],

              if (controller.customerSettings.value.adminNotes != null &&
                  controller.customerSettings.value.adminNotes!.isNotEmpty) ...[
                SizedBox(height: TSizes().spaceBtwItems),
                Text(TTexts.adminNotes.tr,
                    style: Theme.of(context).textTheme.titleLarge),
                SizedBox(height: TSizes().spaceBtwItems / 2),
                Text(controller.customerSettings.value.adminNotes!,
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ],
          ],
        ),
      ),
    );
  }

  /// Hesap durumu + admin notu düzenlemesi (yalnız `superAdmin`).
  ///
  /// Eski `CustomerSettings._showEditSettingsDialog`'un kalanı. Kredi üçlüsü
  /// (Faz 28) ve stoksuz sipariş / özel indirim / minimum tutar üçlüsü bu
  /// diyalogdan çıktı; ikisi de artık şirket başına kendi kartlarında.
  /// `PUT /api/usersettings/{id}` o altı alanı gövdede görürse isteğin
  /// **tamamını 400** ile reddediyor, o yüzden `toUpdateDto()` yalnız bu iki
  /// alanı gönderiyor.
  void _showEditSettingsDialog(
    BuildContext context,
    CustomerDetailController controller,
  ) {
    final adminNotesController = TextEditingController(
      text: controller.customerSettings.value.adminNotes ?? '',
    );
    final isActive = controller.customerSettings.value.isActive.obs;

    Get.dialog(
      Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 600,
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: SingleChildScrollView(
            child: Builder(
              builder: (dialogContext) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          TTexts.editCustomerSettings.tr,
                          style: Theme.of(dialogContext).textTheme.headlineSmall,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Get.closeAllSnackbars();
                          Navigator.of(dialogContext).pop();
                        },
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  SizedBox(height: TSizes().spaceBtwSections),

                  TextFormField(
                    controller: adminNotesController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: TTexts.adminNotes.tr,
                      prefixIcon: const Icon(Iconsax.note),
                      alignLabelWithHint: true,
                    ),
                  ),
                  SizedBox(height: TSizes().spaceBtwInputFields),

                  Obx(
                    () => SwitchListTile(
                      title: Text(TTexts.active.tr),
                      subtitle: Text(TTexts.activeStatusDesc.tr),
                      value: isActive.value,
                      onChanged: (value) => isActive.value = value,
                    ),
                  ),

                  // Hesabı kapatmanın görünmeyen bedeli: şirket başına verilmiş
                  // stoksuz sipariş yetkisi de çalışmaz.
                  Padding(
                    padding: EdgeInsets.only(left: TSizes().md),
                    child: Text(
                      TTexts.inactiveAccountNote.tr,
                      style: Theme.of(dialogContext)
                          .textTheme
                          .bodySmall!
                          .apply(color: TColors().darkGrey),
                    ),
                  ),
                  SizedBox(height: TSizes().spaceBtwSections),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Get.back(),
                        child: Text(TTexts.cancel.tr),
                      ),
                      SizedBox(width: TSizes().spaceBtwItems),
                      ElevatedButton(
                        onPressed: () async {
                          controller.customerSettings.value =
                              controller.customerSettings.value.copyWith(
                            adminNotes: adminNotesController.text.isEmpty
                                ? null
                                : adminNotesController.text,
                            isActive: isActive.value,
                          );

                          Get.back();
                          await controller.updateCustomerSettings();
                        },
                        child: Text(TTexts.save.tr),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
