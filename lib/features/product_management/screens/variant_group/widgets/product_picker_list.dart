import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../models/variant_group_model.dart';
import 'variant_product_tile.dart';

/// Manual product search + multi-select list used by the
/// "create group" and "add members" dialogs (fallback to the auto suggestions).
class ProductPickerList extends StatelessWidget {
  const ProductPickerList({
    super.key,
    required this.searchField,
    required this.searchLoader,
    required this.searchResults,
    required this.isSelected,
    required this.onToggle,
    required this.onSearch,
  });

  final TextEditingController searchField;
  final RxBool searchLoader;
  final RxList<VariantProductPickModel> searchResults;
  final bool Function(String productId) isSelected;
  final void Function(VariantProductPickModel product) onToggle;
  final Future<void> Function(String query) onSearch;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Search input
        Obx(
          () => TextFormField(
            controller: searchField,
            enabled: !searchLoader.value,
            decoration: InputDecoration(
              labelText: TTexts.searchProducts.tr,
              prefixIcon: const Icon(Iconsax.filter_search),
            ),
            onFieldSubmitted: (query) => onSearch(query),
          ),
        ),
        SizedBox(height: TSizes().spaceBtwItems / 2),
        Text(TTexts.searchProductsNote.tr, style: Theme.of(context).textTheme.labelMedium),
        SizedBox(height: TSizes().spaceBtwItems),

        // Search results
        Obx(() {
          if (searchLoader.value) {
            return Column(
              spacing: TSizes().spaceBtwItems,
              children: const [
                TShimmer(width: double.infinity, height: 40),
                TShimmer(width: double.infinity, height: 40),
                TShimmer(width: double.infinity, height: 40),
              ],
            );
          }

          if (searchResults.isEmpty) return const SizedBox.shrink();

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(TTexts.results.tr, style: Theme.of(context).textTheme.bodyLarge),
                  TextButton(
                      onPressed: () => searchResults.clear(),
                      child: Text(TTexts.clear.tr)),
                ],
              ),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: searchResults.length,
                separatorBuilder: (_, __) => SizedBox(height: TSizes().spaceBtwItems / 2),
                itemBuilder: (context, index) {
                  final product = searchResults[index];
                  return Obx(() => VariantProductTile(
                        product: product,
                        selected: isSelected(product.productId),
                        onTap: () => onToggle(product),
                      ));
                },
              ),
            ],
          );
        }),
      ],
    );
  }
}

/// Auto-suggested sibling variants section (base-name search on the seed
/// product). Rendered above the manual search in the picker dialogs.
class SuggestedVariantsSection extends StatelessWidget {
  const SuggestedVariantsSection({
    super.key,
    required this.loading,
    required this.suggestions,
    required this.isSelected,
    required this.onToggle,
  });

  final RxBool loading;
  final RxList<VariantProductPickModel> suggestions;
  final bool Function(String productId) isSelected;
  final void Function(VariantProductPickModel product) onToggle;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (loading.value) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TTextWithIcon(text: TTexts.variantSuggested.tr, icon: Iconsax.magic_star),
            SizedBox(height: TSizes().spaceBtwItems),
            const TShimmer(width: double.infinity, height: 40),
            SizedBox(height: TSizes().spaceBtwItems / 2),
            const TShimmer(width: double.infinity, height: 40),
          ],
        );
      }

      if (suggestions.isEmpty) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TTextWithIcon(
              text: '${TTexts.variantSuggested.tr} (${suggestions.length})',
              icon: Iconsax.magic_star),
          SizedBox(height: TSizes().spaceBtwItems / 2),
          Text(TTexts.variantSuggestedNote.tr, style: Theme.of(context).textTheme.labelMedium),
          SizedBox(height: TSizes().spaceBtwItems),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: suggestions.length,
            separatorBuilder: (_, __) => SizedBox(height: TSizes().spaceBtwItems / 2),
            itemBuilder: (context, index) {
              final product = suggestions[index];
              return Obx(() => VariantProductTile(
                    product: product,
                    selected: isSelected(product.productId),
                    onTap: () => onToggle(product),
                  ));
            },
          ),
          SizedBox(height: TSizes().spaceBtwItems),
          Row(children: [
            Expanded(child: Divider(color: TColors().grey)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: TSizes().sm),
              child: Text(TTexts.variantOrSearch.tr,
                  style: Theme.of(context).textTheme.labelMedium),
            ),
            Expanded(child: Divider(color: TColors().grey)),
          ]),
          SizedBox(height: TSizes().spaceBtwItems),
        ],
      );
    });
  }
}
