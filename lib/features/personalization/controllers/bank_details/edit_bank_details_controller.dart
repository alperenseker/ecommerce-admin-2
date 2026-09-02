import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../data/repositories/bank_details/bank_details_repository.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../models/bank_details_model.dart';
import '../../screens/bank_details/widgets/company_field.dart';
import '../../../erp_management/controllers/app_scope_controller.dart';
import 'bank_details_controller.dart';

class EditBankDetailsController extends GetxController {
  static EditBankDetailsController get instance => Get.find();

  final isActive = true.obs;
  final isLoading = false.obs;
  final formKey = GlobalKey<FormState>();
  final bankName = TextEditingController();
  final iban = TextEditingController();
  final beneficiaryName = TextEditingController();
  final bin = TextEditingController();
  final bik = TextEditingController();
  final kbe = TextEditingController();
  final sortOrder = TextEditingController();
  final selectedCurrency = 'KZT'.obs;

  /// Faz 31 — hesabın şirketi. Kapsam dışı satır listeye zaten gelmiyor
  /// (API 404), yani buradaki seçici yalnız **taşıma** içindir.
  final selectedErpSourceId = RxnString();

  final repository = Get.find<BankDetailsRepository>();
  final bankDetailsController = Get.put(BankDetailsController());

  final bankDetails = BankDetailsModel.empty().obs;
  final bankDetailsId = ''.obs;

  /// Init Data
  Future<void> init() async {
    try {
      // Fetch record if argument was null.
      // The API has no GET-by-id endpoint, so look the record up in the full list.
      if (bankDetails.value.id.isEmpty) {
        isLoading.value = true;
        final allItems = await repository.getAllItems();
        bankDetails.value = allItems.firstWhere(
          (item) => item.id == bankDetailsId.value,
          orElse: () => throw 'Bank details not found',
        );
      }

      final record = bankDetails.value;
      // Split "JSC Halyk Bank (USD)" back into name + currency for the form
      bankName.text = record.bankNameWithoutCurrency;
      selectedCurrency.value = record.currencyCode.isEmpty ? 'KZT' : record.currencyCode;
      iban.text = record.iban;
      beneficiaryName.text = record.beneficiaryName;
      bin.text = record.bin;
      bik.text = record.bik;
      kbe.text = record.kbe;
      sortOrder.text = record.sortOrder.toString();
      isActive.value = record.isActive;
      // Şirketsiz satırı yalnız superAdmin görür; açılır listede o durum
      // boş dizgiyle ("şirketsiz" seçeneği) temsil ediliyor.
      selectedErpSourceId.value = record.erpSourceId ??
          (AppScopeController.instance.isSuperAdmin ? '' : null);
    } catch (e) {
      if (kDebugMode) printError(info: e.toString());
      TNotificationOverlay.error(context: Get.context!, title: TTexts.ohSnap.tr, subTitle: e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  /// Update Bank Details
  Future<void> updateBankDetails(BankDetailsModel record) async {
    try {
      // Start Loading
      isLoading.value = true;

      // Check Internet Connectivity
      final isConnected = await NetworkManager.instance.isConnected();
      if (!isConnected) {
        isLoading.value = false;
        return;
      }

      // Form Validation
      if (!formKey.currentState!.validate()) {
        isLoading.value = false;
        return;
      }

      // Şirket alanı burada da zorunlu: `PUT`'ta alanı hiç göndermemek
      // "şirket değişmesin" demek, ama panelin bilerek boş bıraktığı bir
      // satır kalmasın diye seçim isteniyor.
      final erpSourceId = effectiveBankDetailsErpSourceId(selectedErpSourceId);
      if (erpSourceId == null) {
        isLoading.value = false;
        TNotificationOverlay.error(
          context: Get.context!,
          title: TTexts.ohSnap.tr,
          subTitle: TTexts.bankDetailsCompanyRequired.tr,
        );
        return;
      }

      // Map Data (currency code is appended to the bank name, e.g. "JSC Halyk Bank (USD)")
      record.bankName = BankDetailsModel.composeBankName(bankName.text, selectedCurrency.value);
      record.iban = iban.text.trim().toUpperCase();
      record.beneficiaryName = beneficiaryName.text.trim();
      record.bin = bin.text.trim();
      record.bik = bik.text.trim().toUpperCase();
      record.kbe = kbe.text.trim();
      record.sortOrder = int.tryParse(sortOrder.text.trim()) ?? 0;
      record.isActive = isActive.value;
      record.updatedAt = DateTime.now();
      // 🔴 Satırı BAŞKA bir şirkete taşımak için hem eski hem yeni şirket
      // adminin kapsamında olmalı; değilse API 404 döner ve satır değişmez.
      record.erpSourceId = erpSourceId;

      // Call Repository to Update Bank Details
      await repository.updateItemRecord(record);

      // Update All Data list
      bankDetailsController.updateItemFromLists(record);

      // Remove Loader
      isLoading.value = false;

      // Success Message & Redirect
      TNotificationOverlay.success(
          context: Get.context!, title: TTexts.bankDetailsUpdated.tr, duration: Duration(seconds: 3));

      // Return
      Get.back();
    } catch (e) {
      isLoading.value = false;
      TNotificationOverlay.error(context: Get.context!, title: TTexts.ohSnap.tr, subTitle: e.toString());
    }
  }
}
