import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../data/repositories/bank_details/bank_details_repository.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../models/bank_details_model.dart';
import '../../screens/bank_details/widgets/company_field.dart';
import 'bank_details_controller.dart';

class CreateBankDetailsController extends GetxController {
  static CreateBankDetailsController get instance => Get.find();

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

  /// Faz 31 — hesabın şirketi. `null` = seçilmedi, `''` = **şirketsiz**
  /// (yalnız superAdmin), dolu = şirket kimliği. Tek şirketli adminde alan
  /// kilitli olduğu için burası boş kalır; gerçek değer
  /// [effectiveBankDetailsErpSourceId] ile kapsamdan okunuyor.
  final selectedErpSourceId = RxnString();

  final bankDetailsController = Get.put(BankDetailsController());
  final repository = Get.find<BankDetailsRepository>();

  /// Register new Bank Details
  Future<void> createBankDetails() async {
    try {
      // Check Internet Connectivity
      final isConnected = await NetworkManager.instance.isConnected();
      if (!isConnected) {
        return;
      }

      // Form Validation
      if (!formKey.currentState!.validate()) {
        return;
      }

      // Faz 30 — `admin` için şirket ZORUNLU: alan boşken API 400 döner
      // ("erpSourceId zorunlu"). Ataması olmayan admin buraya düşer; formdaki
      // seçici zaten uyarı gösteriyor, istek hiç gönderilmiyor.
      final erpSourceId = effectiveBankDetailsErpSourceId(selectedErpSourceId);
      if (erpSourceId == null) {
        TNotificationOverlay.error(
          context: Get.context!,
          title: TTexts.ohSnap.tr,
          subTitle: TTexts.bankDetailsCompanyRequired.tr,
        );
        return;
      }

      // Start Loading
      isLoading.value = true;

      // Map Data (currency code is appended to the bank name, e.g. "JSC Halyk Bank (USD)")
      final newRecord = BankDetailsModel(
        id: '',
        bankName: BankDetailsModel.composeBankName(bankName.text, selectedCurrency.value),
        iban: iban.text.trim().toUpperCase(),
        beneficiaryName: beneficiaryName.text.trim(),
        bin: bin.text.trim(),
        bik: bik.text.trim().toUpperCase(),
        kbe: kbe.text.trim(),
        sortOrder: int.tryParse(sortOrder.text.trim()) ?? 0,
        isActive: true,
        createdAt: DateTime.now(),
        // Boş dizgi = şirketsiz (superAdmin); dolu = şirket kimliği.
        erpSourceId: erpSourceId,
      );

      // Call Repository to Create New Bank Details
      newRecord.id = await repository.addNewItem(newRecord);

      // Update All Data list
      bankDetailsController.addItemToLists(newRecord);

      // Reset Form
      resetFields();

      // Remove Loader
      isLoading.value = false;

      // Success Message & Redirect
      TNotificationOverlay.success(
          context: Get.context!, title: TTexts.bankDetailsCreated.tr, duration: Duration(seconds: 3));

      // Return
      Get.back();
    } catch (e) {
      isLoading.value = false;
      TNotificationOverlay.error(context: Get.context!, title: TTexts.ohSnap.tr, subTitle: e.toString());
    }
  }

  /// Method to reset fields
  void resetFields() {
    bankName.clear();
    iban.clear();
    beneficiaryName.clear();
    bin.clear();
    bik.clear();
    kbe.clear();
    sortOrder.clear();
    selectedCurrency.value = 'KZT';
    selectedErpSourceId.value = null;
    isLoading(false);
  }
}
