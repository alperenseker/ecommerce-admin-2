import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/create_customer_controller.dart';

/// Panelden hızlı müşteri kaydı formu.
///
/// Hesap tipine göre **iki farklı alan kümesi** çizilir; çizilmeyen alan
/// doğrulanmaz da (Flutter yalnız ağaçtaki `TextFormField`'ları doğrular),
/// bu yüzden şirketten bireysele geçmek formu kilitlemiyor.
class CreateCustomerForm extends StatelessWidget {
  const CreateCustomerForm({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CreateCustomerController.instance;

    return Obx(
      () => TFormContainer(
        isLoading: controller.isLoading.value,
        padding: EdgeInsets.symmetric(
          vertical: TSizes().defaultSpace * 2,
          horizontal: TSizes().defaultSpace,
        ),
        child: Form(
          key: controller.formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    Text(TTexts.addCustomerDetails.tr, style: Theme.of(context).textTheme.headlineLarge),
                    SizedBox(height: TSizes().xs),
                    Text(
                      TTexts.enterCustomerDetailsPrompt.tr,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                ),
              ),
              SizedBox(height: TSizes().spaceBtwSections),

              /// Hesap tipi — varsayılan **şirket**.
              Text(TTexts.accountType.tr, style: Theme.of(context).textTheme.titleMedium),
              SizedBox(height: TSizes().spaceBtwItems / 2),
              Row(
                children: [
                  TChoiceChip(
                    text: TTexts.accountTypeCompany.tr,
                    selected: controller.isCompany,
                    onSelected: (_) => controller.accountType.value = 'company',
                  ),
                  SizedBox(width: TSizes().spaceBtwItems),
                  TChoiceChip(
                    text: TTexts.accountTypeIndividual.tr,
                    selected: !controller.isCompany,
                    onSelected: (_) => controller.accountType.value = 'retail',
                  ),
                ],
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),

              /// Şirket: BIN/IIN — ad ve müdür sicilden gelir, elle yazılmaz.
              if (controller.isCompany) ...[
                TextFormField(
                  controller: controller.iin,
                  validator: controller.validateIin,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                  decoration: InputDecoration(
                    labelText: TTexts.iinBin.tr,
                    helperText: TTexts.iinBinHelper.tr,
                    helperMaxLines: 2,
                    prefixIcon: Icon(Iconsax.buildings_2, color: TColors().primary),
                  ),
                ),
                SizedBox(height: TSizes().spaceBtwInputFields),
              ],

              /// Bireysel: ad ve soyad.
              if (!controller.isCompany) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: controller.firstName,
                        validator: (value) => TValidator.validateEmptyText(TTexts.firstName.tr, value),
                        decoration: InputDecoration(
                          labelText: TTexts.firstName.tr,
                          prefixIcon: Icon(Iconsax.user, color: TColors().primary),
                        ),
                      ),
                    ),
                    SizedBox(width: TSizes().spaceBtwInputFields),
                    Expanded(
                      child: TextFormField(
                        controller: controller.lastName,
                        validator: (value) => TValidator.validateEmptyText(TTexts.lastName.tr, value),
                        decoration: InputDecoration(
                          labelText: TTexts.lastName.tr,
                          prefixIcon: Icon(Iconsax.user, color: TColors().primary),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: TSizes().spaceBtwInputFields),
              ],

              /// Giriş e-postası — müşteri bununla giriş yapacak.
              TextFormField(
                controller: controller.email,
                validator: (value) => TValidator.validateEmail(value),
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: TTexts.loginEmail.tr,
                  helperText: TTexts.loginEmailHelper.tr,
                  helperMaxLines: 2,
                  prefixIcon: Icon(Iconsax.message, color: TColors().primary),
                ),
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),

              /// Parola — adminin belirlediği giriş parolası.
              TextFormField(
                controller: controller.password,
                obscureText: controller.hidePassword.value,
                validator: controller.validatePassword,
                decoration: InputDecoration(
                  labelText: TTexts.password.tr,
                  helperText: TTexts.passwordHelper.tr,
                  helperMaxLines: 2,
                  prefixIcon: Icon(Iconsax.password_check, color: TColors().primary),
                  suffixIcon: IconButton(
                    onPressed: () => controller.hidePassword.value = !controller.hidePassword.value,
                    icon: Icon(controller.hidePassword.value ? Iconsax.eye_slash : Iconsax.eye),
                  ),
                ),
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),

              /// Telefon.
              TextFormField(
                controller: controller.phoneNumber,
                validator: (value) => TValidator.validateEmptyText(TTexts.phoneNumber.tr, value),
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: TTexts.phoneNumber.tr,
                  prefixIcon: Icon(Iconsax.call, color: TColors().primary),
                ),
              ),
              SizedBox(height: TSizes().spaceBtwSections),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: controller.isLoading.value ? null : () => controller.createCustomer(),
                  child: Text(
                    controller.isLoading.value ? TTexts.processingEllipsis.tr : TTexts.createCustomer.tr,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
