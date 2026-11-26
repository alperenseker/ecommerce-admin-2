import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/customer_card_access.dart';
import '../../../../controllers/customer_product_rules_controller.dart';
import '../../../../models/customer_product_rule_model.dart';
import '../layouts/desktop.dart';

/// Sayfanın üstü: şirket seçimi (kapsamda birden çok şirket varsa), müşterinin
/// o şirketteki bağlamı (fiyat listesi, katalog modu) ve **bir kez** yazılan
/// kilit sebepleri — K35.15 (özel fiyat yalnız `script` kanalında) ve K33.2
/// (yetki). Hiçbir kontrol gizlenmez.
class CustomerRulesHeader extends StatelessWidget {
  const CustomerRulesHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CustomerProductRulesController.instance;
    final theme = Theme.of(context);
    final hint = theme.textTheme.bodySmall!.apply(color: TColors().darkGrey);

    return TContainer(
      child: Obx(() {
        final companies = controller.companies;
        final block = controller.company;

        if (controller.loadError.value.isNotEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(controller.loadError.value,
                  style: theme.textTheme.bodyMedium!.apply(color: Colors.red)),
              SizedBox(height: TSizes().spaceBtwItems),
              OutlinedButton.icon(
                onPressed: controller.isLoading.value ? null : controller.load,
                icon: const Icon(Iconsax.refresh),
                label: Text(TTexts.refresh.tr),
              ),
            ],
          );
        }

        if (block == null) {
          return Text(
            controller.isLoading.value ? TTexts.loading.tr : TTexts.customerRulesNoCompany.tr,
            style: theme.textTheme.bodyMedium,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(TTexts.customerRulesIntro.tr, style: theme.textTheme.bodyMedium),
            SizedBox(height: TSizes().spaceBtwItems),

            // ── şirket seçimi ──
            if (companies.length > 1) ...[
              Wrap(
                spacing: TSizes().sm,
                runSpacing: TSizes().sm,
                children: [
                  for (final c in companies)
                    ChoiceChip(
                      label: Text('${c.displayName} (${c.ruleCount})'),
                      selected: c.erpSourceCode == controller.selectedCode.value,
                      avatar: Icon(Iconsax.buildings_2,
                          size: 16, color: AppScopeController.instance.sourceColor(c.erpSourceCode)),
                      onSelected: (_) => _switchCompany(controller, c.erpSourceCode),
                    ),
                ],
              ),
              SizedBox(height: TSizes().spaceBtwItems),
            ],

            // ── bağlam ──
            Wrap(
              spacing: TSizes().spaceBtwSections,
              runSpacing: TSizes().sm,
              children: [
                _fact(
                  context,
                  icon: Iconsax.money_change,
                  label: TTexts.priceCategory.tr,
                  value: _priceListText(block),
                ),
                _fact(
                  context,
                  icon: Iconsax.shop,
                  label: TTexts.catalogMode.tr,
                  value: block.isSelectedOnly
                      ? '${TTexts.catalogModeSelectedOnly.tr} · ${TTexts.catalogModeVisibleCount.trParams({'count': '${controller.pendingVisibleCount}'})}'
                      : TTexts.catalogModeFull.tr,
                  color: block.isSelectedOnly ? Colors.orange.shade800 : null,
                ),
                _fact(
                  context,
                  icon: Iconsax.box,
                  label: TTexts.customerRulesOrderChannel.tr,
                  value: block.orderChannel == OrderChannel.script
                      ? TTexts.customerRulesChannelScript.tr
                      : TTexts.customerRulesChannelLegacy.tr,
                ),
              ],
            ),
            SizedBox(height: TSizes().xs),
            Text(TTexts.customerRulesCatalogModeHint.tr, style: hint),

            if (block.isSelectedOnly && controller.pendingVisibleCount == 0) ...[
              SizedBox(height: TSizes().xs),
              Text(TTexts.catalogModeNothingVisible.tr,
                  style: theme.textTheme.bodySmall!.apply(color: Colors.red.shade700)),
            ],

            // ── kilit sebepleri: BİR KEZ ──
            if (!block.specialPriceAllowed) ...[
              SizedBox(height: TSizes().sm),
              _note(context, Iconsax.lock, TTexts.customerRulesSpecialPriceLocked.tr),
            ],
            if (!CustomerCardAccess.canWrite) ...[
              SizedBox(height: TSizes().sm),
              _note(context, Iconsax.lock, TTexts.customerCardNoPermission.tr),
            ],
          ],
        );
      }),
    );
  }

  void _switchCompany(CustomerProductRulesController controller, String code) {
    if (code == controller.selectedCode.value) return;
    if (!controller.hasChanges) {
      controller.selectCompany(code);
      return;
    }
    confirmDiscard(onDiscard: () {
      controller.discardChanges();
      controller.selectCompany(code);
    });
  }

  String _priceListText(CustomerProductRuleCompany block) {
    if (block.priceCategoryId == null) return TTexts.customerRulesNoPriceList.tr;
    final name = block.priceCategoryName ?? block.priceCategoryCode ?? '';
    final code = block.priceCategoryCode;
    final label = code != null && code != name ? '$name · $code' : name;
    final origin = block.priceOrigin == 'default'
        ? TTexts.customerRulesPriceOriginDefault.tr
        : TTexts.customerRulesPriceOriginUser.tr;
    final currency = block.priceCurrency != null ? ' (${block.priceCurrency})' : '';
    return '$label$currency — $origin';
  }

  Widget _fact(BuildContext context,
      {required IconData icon, required String label, required String value, Color? color}) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color ?? TColors().darkGrey),
        SizedBox(width: TSizes().xs),
        Text('$label: ', style: theme.textTheme.bodyMedium),
        Text(value, style: theme.textTheme.titleSmall!.apply(color: color)),
      ],
    );
  }

  Widget _note(BuildContext context, IconData icon, String text) {
    final color = Colors.orange.shade800;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        SizedBox(width: TSizes().xs),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodySmall!.apply(color: color)),
        ),
      ],
    );
  }
}
