import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/category/category_products_controller.dart';
import '../../../../models/category_model.dart';

/// Sol panel: aranabilir kategori ağacı. Satıra tıklamak kategoriyi seçer,
/// ok ikonu alt kategorileri açar/kapatır.
class CategoryTreePanel extends StatelessWidget {
  const CategoryTreePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CategoryProductsController.instance;

    return TContainer(
      padding: EdgeInsets.all(TSizes().md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            onChanged: (value) => controller.categoryQuery.value = value,
            decoration: InputDecoration(
              isDense: true,
              hintText: TTexts.categoryProductsSearchCategory.tr,
              prefixIcon: const Icon(Iconsax.search_normal, size: 18),
            ),
          ),
          SizedBox(height: TSizes().sm),
          Expanded(
            child: Obx(() {
              if (controller.categoryController.isLoading.value && controller.categoryController.allItems.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              // ListView.builder satırları Obx dışında kurar; izlenen tüm
              // değerler burada okunup satırlara hazır veriliyor.
              final nodes = _visibleNodes(controller);
              final counts = controller.directProductCounts;
              final selectedId = controller.selectedCategoryId.value;

              return ListView.builder(
                itemCount: nodes.length,
                itemBuilder: (_, index) {
                  final node = nodes[index];
                  return _CategoryRow(
                    node: node,
                    selected: node.category.id == selectedId,
                    productCount: counts[node.category.id] ?? 0,
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  List<_TreeNode> _visibleNodes(CategoryProductsController controller) {
    final categories = controller.categoryController.allItems;

    // Aramada ağaç yerine yol bilgisiyle düz liste.
    if (controller.categoryQuery.value.trim().isNotEmpty) {
      return controller.categorySearchResults
          .map((c) => _TreeNode(c, depth: 0, hasChildren: false, expanded: false, path: controller.categoryPath(c)))
          .toList();
    }

    final childrenByParent = <String, List<CategoryModel>>{};
    for (final category in categories) {
      childrenByParent.putIfAbsent(category.parentId, () => []).add(category);
    }

    final expanded = controller.expandedIds;
    final nodes = <_TreeNode>[];
    void walk(String parentId, int depth) {
      if (depth > 20) return;
      for (final category in childrenByParent[parentId] ?? const <CategoryModel>[]) {
        final hasChildren = childrenByParent.containsKey(category.id);
        final isExpanded = hasChildren && expanded.contains(category.id);
        nodes.add(_TreeNode(category, depth: depth, hasChildren: hasChildren, expanded: isExpanded));
        if (isExpanded) walk(category.id, depth + 1);
      }
    }

    walk('', 0);
    return nodes;
  }
}

class _TreeNode {
  const _TreeNode(this.category, {required this.depth, required this.hasChildren, required this.expanded, this.path});

  final CategoryModel category;
  final int depth;
  final bool hasChildren;
  final bool expanded;

  /// Yalnız arama sonuçlarında: "Üst › Alt".
  final String? path;
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.node, required this.selected, required this.productCount});

  final _TreeNode node;
  final bool selected;
  final int productCount;

  @override
  Widget build(BuildContext context) {
    final controller = CategoryProductsController.instance;
    final scope = AppScopeController.instance;
    final category = node.category;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: selected ? TColors().primary.withValues(alpha: 0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(TSizes().sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(TSizes().sm),
          onTap: () => controller.selectCategory(category.id),
          child: Padding(
            padding: EdgeInsets.only(left: 4 + node.depth * 16.0, right: 8, top: 6, bottom: 6),
            child: Row(
              children: [
                if (node.hasChildren)
                  InkWell(
                    borderRadius: BorderRadius.circular(100),
                    onTap: () => controller.toggleExpanded(category.id),
                    child: Icon(node.expanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right, size: 20),
                  )
                else
                  const SizedBox(width: 20),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyLarge?.copyWith(
                          fontWeight: selected || node.depth == 0 ? FontWeight.w600 : FontWeight.normal,
                          color: selected ? TColors().primary : null,
                        ),
                      ),
                      if (node.path != null)
                        Text(
                          node.path!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(color: Colors.grey),
                        ),
                    ],
                  ),
                ),
                // Kök = şirketin düğümü; birden çok şirket görülüyorsa rozet.
                if (category.isRoot && scope.showsMultipleSources && category.erpSourceCode.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  scope.sourceChip(category.erpSourceCode, compact: true),
                ],
                if (productCount > 0) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: TColors().primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('$productCount', style: textTheme.labelMedium?.copyWith(color: TColors().primary)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
