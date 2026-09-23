import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../common/widgets/images/network_thumb.dart';
import '../../../../../../routes/routes.dart';
import '../../../../../../utils/constants/image_strings.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../../product_management/models/product_model.dart';
import '../../../../controllers/category/category_products_controller.dart';
import 'add_products_dialog.dart';

/// Sağ panel: seçili kategorinin ürünleri, arama, hızlı ekleme ve çıkarma.
class CategoryProductsPanel extends StatelessWidget {
  const CategoryProductsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CategoryProductsController.instance;
    final textTheme = Theme.of(context).textTheme;

    return TContainer(
      padding: EdgeInsets.all(TSizes().md),
      child: Obx(() {
        final category = controller.selectedCategory;
        if (category == null) {
          if (controller.isLoading) return const Center(child: CircularProgressIndicator());
          return _EmptyState(icon: Iconsax.category, message: TTexts.categoryProductsSelectHint.tr);
        }

        // Satırlar ListView.builder'da Obx dışında kuruluyor; izlenen
        // değerler burada okunuyor.
        final products = controller.productsInCategory;
        final busyIds = controller.busyProductIds.toSet();
        final includeSubcategories = controller.includeSubcategories.value;
        final isAdding = controller.isAdding.value;
        final isSearching = controller.productQuery.value.trim().isNotEmpty;
        final hasChildren = controller.childrenOf(category.id).isNotEmpty;
        final canEdit = controller.canEditProducts;
        final path = controller.categoryPath(category);

        // Liste bir kez yüklenip bellekte tutuluyor: başka bir ekranda
        // yayına alınan ürün ancak yenilemeyle gelir.
        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: controller.isLoading ? null : () => controller.refreshData(),
              icon: controller.isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh),
            ),
            if (canEdit) ...[
              SizedBox(width: TSizes().sm),
              ElevatedButton.icon(
                onPressed: isAdding ? null : () => showAddProductsDialog(context),
                icon: isAdding
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Iconsax.add, size: 18),
                label: Text(TTexts.categoryProductsAdd.tr),
              ),
            ],
          ],
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Başlık: kategori adı, yolu, ürün sayısı ve ekleme düğmesi
            LayoutBuilder(builder: (context, constraints) {
              final title = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(category.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.headlineSmall),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: TColors().primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('${products.length}', style: TextStyle(color: TColors().primary)),
                      ),
                    ],
                  ),
                  if (path != category.name)
                    Text(path, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall?.copyWith(color: Colors.grey)),
                ],
              );

              if (constraints.maxWidth < 480) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, SizedBox(height: TSizes().sm), actions],
                );
              }
              return Row(children: [Expanded(child: title), SizedBox(width: TSizes().spaceBtwItems), actions]);
            }),
            const SizedBox(height: 4),
            Text(TTexts.categoryProductsPublishedOnly.tr, style: textTheme.bodySmall?.copyWith(color: Colors.grey)),
            SizedBox(height: TSizes().spaceBtwItems),

            // Arama ve alt kategori anahtarı
            Wrap(
              spacing: TSizes().spaceBtwItems,
              runSpacing: TSizes().sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: TextField(
                    // Kategori değişince arama kutusu sıfırlansın.
                    key: ValueKey('product_search_${category.id}'),
                    onChanged: (value) => controller.productQuery.value = value,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: TTexts.categoryProductsSearchProduct.tr,
                      prefixIcon: const Icon(Iconsax.search_normal, size: 18),
                    ),
                  ),
                ),
                if (hasChildren)
                  InkWell(
                    borderRadius: BorderRadius.circular(TSizes().sm),
                    onTap: () => controller.includeSubcategories.toggle(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: includeSubcategories,
                          onChanged: (value) => controller.includeSubcategories.value = value ?? false,
                        ),
                        Text(TTexts.categoryProductsIncludeSub.tr),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
              ],
            ),
            SizedBox(height: TSizes().sm),
            const Divider(),

            // Ürün listesi
            Expanded(
              child: products.isEmpty
                  ? (controller.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _EmptyState(
                          icon: Iconsax.box,
                          message: isSearching ? TTexts.categoryProductsNoCandidates.tr : TTexts.categoryProductsEmpty.tr,
                        ))
                  : ListView.separated(
                      itemCount: products.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        final product = products[index];
                        // Alt kategoriler dahilken ürünün asıl kategorisi görünsün.
                        final productCategory = includeSubcategories && product.categoryId != category.id
                            ? controller.categoryById(product.categoryId)?.name
                            : null;
                        return _ProductRow(
                          product: product,
                          busy: busyIds.contains(product.id),
                          canEdit: canEdit,
                          categoryName: productCategory,
                        );
                      },
                    ),
            ),
          ],
        );
      }),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.product, required this.busy, required this.canEdit, this.categoryName});

  final ProductModel product;
  final bool busy;
  final bool canEdit;
  final String? categoryName;

  @override
  Widget build(BuildContext context) {
    final controller = CategoryProductsController.instance;
    final scope = AppScopeController.instance;
    final textTheme = Theme.of(context).textTheme;
    final code = (product.sku ?? '').isNotEmpty ? product.sku! : (product.erpProductId ?? '');
    final details = [
      if (code.isNotEmpty) code,
      product.getProductPrice,
      '${TTexts.stock.tr}: ${product.getStockTotal}',
    ].join('  ·  ');

    return InkWell(
      // Ürün adına tıklamak ürün tablosundaki gibi detay sayfasını açar.
      onTap: canEdit
          ? () => Get.toNamed(TRoutes.editProduct, arguments: product, parameters: {'id': product.id})
          : null,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: TSizes().sm),
        child: Row(
          children: [
            productThumb(product, size: 48),
            SizedBox(width: TSizes().spaceBtwItems),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(details, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall?.copyWith(color: Colors.grey)),
                  if (categoryName != null)
                    Text(categoryName!, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall?.copyWith(color: TColors().primary)),
                ],
              ),
            ),
            if (scope.showsMultipleSources) ...[
              SizedBox(width: TSizes().sm),
              scope.sourceChip(product.erpSource, compact: true, fallback: TTexts.orderLegacyNoCompany.tr),
            ],
            if (canEdit)
              SizedBox(
                width: 48,
                child: busy
                    ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                    : IconButton(
                        tooltip: TTexts.categoryProductsRemove.tr,
                        icon: const Icon(Iconsax.minus_cirlce, color: Colors.red),
                        onPressed: () => controller.removeProduct(product),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Ürün küçük resmi; görsel yoksa varsayılan görsel.
Widget productThumb(ProductModel product, {required double size}) {
  final url = product.thumbnail ?? '';
  if (url.isNotEmpty) return TNetworkThumb(url: url, width: size, height: size, padding: 4);
  return TImage(image: TImages.defaultImage, imageType: ImageType.asset, width: size, height: size, padding: 4);
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Colors.grey),
            SizedBox(height: TSizes().spaceBtwItems),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
