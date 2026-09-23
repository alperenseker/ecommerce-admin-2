import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../product_management/models/product_model.dart';
import '../../../../controllers/category/category_products_controller.dart';
import '../../../../models/category_model.dart';
import 'category_products_panel.dart';

/// Seçili kategoriye hızlı ürün ekleme diyaloğu. Seçilen ürünler onaylanınca
/// kategoriye taşınır.
Future<void> showAddProductsDialog(BuildContext context) async {
  final controller = CategoryProductsController.instance;
  final category = controller.selectedCategory;
  if (category == null) return;

  final selected = await showDialog<List<ProductModel>>(
    context: context,
    builder: (_) => _AddProductsDialog(category: category),
  );
  if (selected != null && selected.isNotEmpty) await controller.addProducts(selected);
}

class _AddProductsDialog extends StatefulWidget {
  const _AddProductsDialog({required this.category});

  final CategoryModel category;

  @override
  State<_AddProductsDialog> createState() => _AddProductsDialogState();
}

class _AddProductsDialogState extends State<_AddProductsDialog> {
  /// Binlerce ürünlük listede çizim maliyetini sınırlamak için; fazlası
  /// aramayla daraltılır.
  static const _maxVisible = 200;

  final controller = CategoryProductsController.instance;
  final _selected = <String, ProductModel>{};
  String _query = '';
  bool _onlyUncategorized = false;

  void _toggle(ProductModel product) {
    setState(() {
      if (_selected.remove(product.id) == null) _selected[product.id] = product;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final candidates = controller.addCandidates(query: _query, onlyUncategorized: _onlyUncategorized);
    final visible = candidates.take(_maxVisible).toList();
    final selectedVisible = visible.where((p) => _selected.containsKey(p.id)).length;

    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 720, maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: Padding(
          padding: EdgeInsets.all(TSizes().lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                TTexts.categoryProductsAddTitle.trParams({'category': widget.category.name}),
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                '${TTexts.categoryProductsPublishedOnly.tr} ${TTexts.categoryProductsMoveNote.tr}',
                style: textTheme.bodySmall?.copyWith(color: Colors.grey),
              ),
              SizedBox(height: TSizes().spaceBtwItems),
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: TTexts.categoryProductsAddSearch.tr,
                  prefixIcon: const Icon(Iconsax.search_normal, size: 18),
                ),
              ),
              SizedBox(height: TSizes().sm),

              // Görünenlerin tümünü seç + yalnız kategorisiz ürünler
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: TSizes().spaceBtwItems,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        tristate: true,
                        value: selectedVisible == 0 ? false : (selectedVisible == visible.length ? true : null),
                        onChanged: visible.isEmpty
                            ? null
                            : (_) => setState(() {
                                  if (selectedVisible == visible.length) {
                                    for (final p in visible) {
                                      _selected.remove(p.id);
                                    }
                                  } else {
                                    for (final p in visible) {
                                      _selected[p.id] = p;
                                    }
                                  }
                                }),
                      ),
                      Text('${_selected.length} / ${candidates.length}'),
                    ],
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(TSizes().sm),
                    onTap: () => setState(() => _onlyUncategorized = !_onlyUncategorized),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: _onlyUncategorized,
                          onChanged: (value) => setState(() => _onlyUncategorized = value ?? false),
                        ),
                        Text(TTexts.categoryProductsOnlyUncategorized.tr),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                ],
              ),
              if (candidates.length > _maxVisible)
                Text(
                  TTexts.categoryProductsTooMany.trParams({'count': '$_maxVisible'}),
                  style: textTheme.bodySmall?.copyWith(color: Colors.orange),
                ),
              const Divider(),

              Flexible(
                child: visible.isEmpty
                    ? Padding(
                        padding: EdgeInsets.all(TSizes().defaultSpace),
                        child: Text(TTexts.categoryProductsNoCandidates.tr, textAlign: TextAlign.center),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: visible.length,
                        itemBuilder: (_, index) {
                          final product = visible[index];
                          return _CandidateRow(
                            product: product,
                            selected: _selected.containsKey(product.id),
                            currentCategory: controller.categoryById(product.categoryId)?.name,
                            onTap: () => _toggle(product),
                          );
                        },
                      ),
              ),
              const Divider(),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(TTexts.cancel.tr)),
                  SizedBox(width: TSizes().sm),
                  ElevatedButton(
                    onPressed: _selected.isEmpty ? null : () => Navigator.of(context).pop(_selected.values.toList()),
                    child: Text(TTexts.categoryProductsAddConfirm.trParams({'count': '${_selected.length}'})),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CandidateRow extends StatelessWidget {
  const _CandidateRow({required this.product, required this.selected, required this.onTap, this.currentCategory});

  final ProductModel product;
  final bool selected;
  final VoidCallback onTap;

  /// Ürünün şu anki kategorisi; eklenirse buradan taşınır.
  final String? currentCategory;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final code = (product.sku ?? '').isNotEmpty ? product.sku! : (product.erpProductId ?? '');
    final hasCategory = (product.categoryId ?? '').isNotEmpty;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Checkbox(value: selected, onChanged: (_) => onTap()),
            productThumb(product, size: 40),
            SizedBox(width: TSizes().sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.bodyLarge),
                  Text(
                    [if (code.isNotEmpty) code, product.getProductPrice].join('  ·  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: Colors.grey),
                  ),
                ],
              ),
            ),
            SizedBox(width: TSizes().sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: (hasCategory ? Colors.orange : Colors.grey).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  hasCategory ? (currentCategory ?? '—') : TTexts.categoryProductsUncategorized.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(color: hasCategory ? Colors.orange.shade800 : Colors.grey),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
