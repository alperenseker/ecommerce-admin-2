import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../controllers/bank_details/edit_bank_details_controller.dart';
import '../../../../models/bank_details_model.dart';
import '../../widgets/company_field.dart';

class EditBankDetailsForm extends StatelessWidget {
  const EditBankDetailsForm({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(EditBankDetailsController());

    return Obx(
      () => TFormContainer(
        isLoading: controller.isLoading.value,
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: Form(
          key: controller.formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Heading
              SizedBox(height: TSizes().sm),
              TTextWithIcon(text: TTexts.bankDetailsEdit.tr, icon: Iconsax.bank),
              SizedBox(height: TSizes().spaceBtwSections),

              // Faz 31 — hesabın şirketi. Kapsam dışı satır listeye hiç
              // gelmediği için bu seçici yalnız **taşıma** işine yarıyor.
              BankDetailsCompanyField(selected: controller.selectedErpSourceId),
              SizedBox(height: TSizes().spaceBtwInputFields),

              // Bank Name & Currency
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: controller.bankName,
                      validator: (value) => TValidator.validateEmptyText('Bank Name', value),
                      decoration: const InputDecoration(
                        labelText: 'Bank Name',
                        prefixIcon: Icon(Iconsax.bank),
                        suffixIcon: Tooltip(
                          message:
                              'Bank name without the currency code, e.g. "JSC Halyk Bank". The selected currency is appended automatically as "(KZT)" — the web checkout uses it to build the currency tabs.',
                          child: Icon(Iconsax.info_circle),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: TSizes().spaceBtwInputFields),
                  Expanded(child: _currencyDropdown(controller)),
                ],
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),

              // IBAN & Beneficiary
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: controller.iban,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return 'IBAN is required.';
                        if (!RegExp(r'^KZ[0-9A-Z]{18}$').hasMatch(value.trim().toUpperCase())) {
                          return 'IBAN must be KZ followed by 18 characters, e.g. KZ356010311000189621.';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'IBAN',
                        prefixIcon: Icon(Iconsax.card),
                        suffixIcon: Tooltip(
                          message: 'Account number in IBAN format: KZ followed by 18 characters.',
                          child: Icon(Iconsax.info_circle),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: TSizes().spaceBtwInputFields),
                  Expanded(
                    child: TextFormField(
                      controller: controller.beneficiaryName,
                      validator: (value) => TValidator.validateEmptyText('Beneficiary Name', value),
                      decoration: const InputDecoration(
                        labelText: 'Beneficiary Name',
                        prefixIcon: Icon(Iconsax.building),
                        suffixIcon: Tooltip(
                          message: 'Legal name of the payment receiver, e.g. "TOO Sieger Kunststoff".',
                          child: Icon(Iconsax.info_circle),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),

              // BIN, BIK & KBE
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: controller.bin,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return 'BIN is required.';
                        if (!RegExp(r'^\d{12}$').hasMatch(value.trim())) return 'BIN must be 12 digits.';
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'BIN',
                        prefixIcon: Icon(Iconsax.hashtag),
                        suffixIcon: Tooltip(
                          message: 'Business identification number of the beneficiary (12 digits).',
                          child: Icon(Iconsax.info_circle),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: TSizes().spaceBtwInputFields),
                  Expanded(
                    child: TextFormField(
                      controller: controller.bik,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return 'BIK is required.';
                        if (!RegExp(r'^[A-Z0-9]{8}([A-Z0-9]{3})?$').hasMatch(value.trim().toUpperCase())) {
                          return 'BIK (SWIFT) must be 8 or 11 characters, e.g. HSBKKZKX.';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'BIK',
                        prefixIcon: Icon(Iconsax.code),
                        suffixIcon: Tooltip(
                          message: 'Bank identification code (SWIFT/BIC), e.g. HSBKKZKX.',
                          child: Icon(Iconsax.info_circle),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: TSizes().spaceBtwInputFields),
                  Expanded(
                    child: TextFormField(
                      controller: controller.kbe,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return 'KBE is required.';
                        if (!RegExp(r'^\d{2}$').hasMatch(value.trim())) return 'KBE must be 2 digits.';
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'KBE',
                        prefixIcon: Icon(Iconsax.percentage_square),
                        suffixIcon: Tooltip(
                          message: 'Beneficiary code (2 digits), e.g. 17.',
                          child: Icon(Iconsax.info_circle),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),

              // Sort Order
              TextFormField(
                controller: controller.sortOrder,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  if (int.tryParse(value.trim()) == null) return 'Sort order must be a number.';
                  return null;
                },
                decoration: const InputDecoration(
                  labelText: 'Sort Order',
                  prefixIcon: Icon(Iconsax.sort),
                  suffixIcon: Tooltip(
                    message: 'Records are listed in ascending order of this value. Leave empty for 0.',
                    child: Icon(Iconsax.info_circle),
                  ),
                ),
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),

              // Aktiflik kutusu — müşteriden gizlemenin yolu bu. Faz 31-EK'te
              // silme ucu da eklendi ama o GERİ ALINAMAZ; gündelik iş bu kutudur.
              Obx(
                () => CheckboxMenuButton(
                  value: controller.isActive.value,
                  onChanged: (value) => controller.isActive.value = value ?? false,
                  trailingIcon: Tooltip(
                    message: 'Inactive records are not shown on the checkout page. Use this instead of deleting.',
                    child: Icon(Iconsax.info_circle),
                  ),
                  child: Text(TTexts.isActive.tr),
                ),
              ),
              SizedBox(height: TSizes().spaceBtwInputFields * 2),

              Obx(
                () => AnimatedSwitcher(
                  duration: const Duration(seconds: 1),
                  child: controller.isLoading.value
                      ? const Center(child: CircularProgressIndicator())
                      : SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => controller.updateBankDetails(controller.bankDetails.value),
                            child: Text(TTexts.update.tr),
                          ),
                        ),
                ),
              ),
              SizedBox(height: TSizes().spaceBtwInputFields * 2),
            ],
          ),
        ),
      ),
    );
  }

  // Currency dropdown using TDropdown (appended to the bank name as "(KZT)" on save)
  Widget _currencyDropdown(EditBankDetailsController controller) {
    return TDropdown<String>(
      labelText: 'Currency',
      hintText: 'Select currency',
      selectedItem: controller.selectedCurrency.value,
      items: (query, _) async {
        return BankDetailsModel.supportedCurrencies
            .where((currency) => currency.toLowerCase().contains(query.toLowerCase()))
            .toList();
      },
      itemAsString: (currency) => currency,
      onChanged: (currency) {
        if (currency != null) controller.selectedCurrency.value = currency;
      },
      compareFn: (item1, item2) => item1 == item2,
    );
  }
}
