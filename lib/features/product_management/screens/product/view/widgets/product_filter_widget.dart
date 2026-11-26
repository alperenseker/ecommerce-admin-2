// ── Sidebar Filter Panel ──────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/currency.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';
import '../../../../../../common/widgets/warehouses/warehouse_picker.dart';
import '../../../../controllers/product/product_controller.dart';

class ProductSidebarFilter extends StatefulWidget {
  const ProductSidebarFilter({super.key, required this.controller});

  final ProductController controller;

  @override
  State<ProductSidebarFilter> createState() => _ProductSidebarFilterState();
}

class _ProductSidebarFilterState extends State<ProductSidebarFilter> {
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();
  final TextEditingController _minStockController = TextEditingController();
  final TextEditingController _maxStockController = TextEditingController();
  final TextEditingController _minImagesController = TextEditingController();
  final TextEditingController _maxImagesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _syncFromController();
  }

  void _syncFromController() {
    final c = widget.controller;
    if (c.filterMinPrice.value != null) {
      _minPriceController.text = c.filterMinPrice.value!.toStringAsFixed(0);
    }
    if (c.filterMaxPrice.value != null) {
      _maxPriceController.text = c.filterMaxPrice.value!.toStringAsFixed(0);
    }
    if (c.filterMinStock.value != null) {
      _minStockController.text = c.filterMinStock.value!.toStringAsFixed(0);
    }
    if (c.filterMaxStock.value != null) {
      _maxStockController.text = c.filterMaxStock.value!.toStringAsFixed(0);
    }
    if (c.filterMinImages.value != null) {
      _minImagesController.text = c.filterMinImages.value!.toStringAsFixed(0);
    }
    if (c.filterMaxImages.value != null) {
      _maxImagesController.text = c.filterMaxImages.value!.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _minStockController.dispose();
    _maxStockController.dispose();
    _minImagesController.dispose();
    _maxImagesController.dispose();
    super.dispose();
  }

  void _applyPriceRange() {
    widget.controller.filterMinPrice.value =
        double.tryParse(_minPriceController.text.trim());
    widget.controller.filterMaxPrice.value =
        double.tryParse(_maxPriceController.text.trim());
  }

  void _applyStockRange() {
    widget.controller.filterMinStock.value =
        int.tryParse(_minStockController.text.trim());
    widget.controller.filterMaxStock.value =
        int.tryParse(_maxStockController.text.trim());
  }

  void _applyImageRange() {
    widget.controller.filterMinImages.value =
        int.tryParse(_minImagesController.text.trim());
    widget.controller.filterMaxImages.value =
        int.tryParse(_maxImagesController.text.trim());
  }

  void _applyAll() {
    _applyPriceRange();
    _applyStockRange();
    _applyImageRange();
  }

  void _clearAll() {
    setState(() {
      _minPriceController.clear();
      _maxPriceController.clear();
      _minStockController.clear();
      _maxStockController.clear();
      _minImagesController.clear();
      _maxImagesController.clear();
    });
    widget.controller.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = TColors().primary;

    return SizedBox(
      width: 220,
      child: Padding(
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header ───────────────────────────────────────────
            Row(
              children: [
                Icon(Icons.filter_list, size: 16, color: primary),
                SizedBox(width: TSizes().xs),
                Text(TTexts.filters.tr, style: theme.textTheme.titleMedium),
                const Spacer(),
                Obx(
                  () => widget.controller.hasActiveFilters
                      ? GestureDetector(
                          onTap: _clearAll,
                          child: Text(
                            TTexts.clear.tr,
                            style: theme.textTheme.labelMedium!
                                .copyWith(color: Colors.red.shade400),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
            Divider(height: TSizes().spaceBtwItems * 2),

            // ── Warehouse (FAZ 46) ────────────────────────────────
            // Seçili depolardan birinde şu an stoğu olan ürünler (K46.2);
            // diğer süzgeçlerle VE'lenir. Depo listesi gelmediyse (uç henüz
            // yayında değil, FAZ 46 SQL'i koşulmadı, depo verisi yok) bölüm
            // hiç çizilmez — panel bugünkü gibi çalışır.
            Obx(() {
              final c = widget.controller;
              if (c.warehouses.isEmpty) return const SizedBox.shrink();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SidebarSectionLabel(label: TTexts.warehouseFilterLabel.tr),
                  SizedBox(height: TSizes().sm),
                  WarehouseMultiSelectField(
                    compact: true,
                    warehouses: c.warehouses.toList(),
                    selected: c.filterWarehouseGuids.value,
                    loading: c.warehouseFilterLoading.value,
                    onChanged: c.setWarehouseFilter,
                  ),
                  SizedBox(height: TSizes().spaceBtwItems),
                ],
              );
            }),

            // ── Price Range ───────────────────────────────────────
            _SidebarSectionLabel(label: TTexts.priceRange.tr),
            SizedBox(height: TSizes().sm),
            _CompactRangeRow(
              minController: _minPriceController,
              maxController: _maxPriceController,
              minHint: TTexts.filterMin.tr,
              maxHint: TTexts.filterMax.tr,
              prefix: AppCurrency.symbol,
              onEditingComplete: _applyPriceRange,
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // ── Stock Range ───────────────────────────────────────
            _SidebarSectionLabel(label: TTexts.stockRange.tr),
            SizedBox(height: TSizes().sm),
            _CompactRangeRow(
              minController: _minStockController,
              maxController: _maxStockController,
              minHint: TTexts.filterMin.tr,
              maxHint: TTexts.filterMax.tr,
              onEditingComplete: _applyStockRange,
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // ── Image Count ───────────────────────────────────────
            _SidebarSectionLabel(label: TTexts.imageCount.tr),
            SizedBox(height: TSizes().sm),
            _CompactRangeRow(
              minController: _minImagesController,
              maxController: _maxImagesController,
              minHint: TTexts.filterMin.tr,
              maxHint: TTexts.filterMax.tr,
              onEditingComplete: _applyImageRange,
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // ── Featured ──────────────────────────────────────────
            _SidebarSectionLabel(label: TTexts.featured.tr),
            SizedBox(height: TSizes().sm),
            Obx(
              () => _SidebarTriToggle(
                value: widget.controller.filterFeatured.value,
                onChanged: (v) => widget.controller.filterFeatured.value = v,
              ),
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // ── New Arrival ───────────────────────────────────────
            _SidebarSectionLabel(label: TTexts.newArrival.tr),
            SizedBox(height: TSizes().sm),
            Obx(
              () => _SidebarTriToggle(
                value: widget.controller.filterNewArrival.value,
                onChanged: (v) => widget.controller.filterNewArrival.value = v,
              ),
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // ── Active ────────────────────────────────────────────
            _SidebarSectionLabel(label: TTexts.active.tr),
            SizedBox(height: TSizes().sm),
            Obx(
              () => _SidebarTriToggle(
                value: widget.controller.filterActive.value,
                onChanged: (v) => widget.controller.filterActive.value = v,
              ),
            ),
            SizedBox(height: TSizes().spaceBtwSections),

            // ── Apply button ──────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _applyAll,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(TSizes().borderRadiusMd),
                  ),
                ),
                child: Text(
                  TTexts.applyFilters.tr,
                  style:
                      theme.textTheme.labelLarge!.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────────

class _SidebarSectionLabel extends StatelessWidget {
  const _SidebarSectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelLarge!.copyWith(
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w600,
            fontSize: 11,
            letterSpacing: 0.6,
          ),
    );
  }
}

// ── Compact range row (Min — Max) ─────────────────────────────────────────────

class _CompactRangeRow extends StatelessWidget {
  const _CompactRangeRow({
    required this.minController,
    required this.maxController,
    required this.minHint,
    required this.maxHint,
    this.prefix,
    required this.onEditingComplete,
  });

  final TextEditingController minController;
  final TextEditingController maxController;
  final String minHint;
  final String maxHint;
  final String? prefix;
  final VoidCallback onEditingComplete;

  @override
  Widget build(BuildContext context) {
    InputDecoration inputDecoration(String hint) => InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 12),
          prefixText: prefix != null ? '$prefix ' : null,
          prefixStyle: const TextStyle(fontSize: 12),
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(TSizes().borderRadiusMd),
          ),
        );

    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: minController,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 12),
            decoration: inputDecoration(minHint),
            onEditingComplete: onEditingComplete,
            onFieldSubmitted: (_) => onEditingComplete(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '—',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
          ),
        ),
        Expanded(
          child: TextFormField(
            controller: maxController,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 12),
            decoration: inputDecoration(maxHint),
            onEditingComplete: onEditingComplete,
            onFieldSubmitted: (_) => onEditingComplete(),
          ),
        ),
      ],
    );
  }
}

// ── Compact tri-state toggle (All / Yes / No) ─────────────────────────────────

class _SidebarTriToggle extends StatelessWidget {
  const _SidebarTriToggle({
    required this.value,
    required this.onChanged,
  });

  final bool? value;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(TSizes().borderRadiusMd),
      ),
      child: Row(
        children: [
          _SidebarToggleChip(
            label: TTexts.filterAll.tr,
            selected: value == null,
            isFirst: true,
            isLast: false,
            onTap: () => onChanged(null),
          ),
          _SidebarToggleChip(
            label: TTexts.filterYes.tr,
            selected: value == true,
            isFirst: false,
            isLast: false,
            onTap: () => onChanged(true),
          ),
          _SidebarToggleChip(
            label: TTexts.filterNo.tr,
            selected: value == false,
            isFirst: false,
            isLast: true,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _SidebarToggleChip extends StatelessWidget {
  const _SidebarToggleChip({
    required this.label,
    required this.selected,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = TColors().primary;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color:
                selected ? primary.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.horizontal(
              left: isFirst
                  ? Radius.circular(TSizes().borderRadiusMd)
                  : Radius.zero,
              right: isLast
                  ? Radius.circular(TSizes().borderRadiusMd)
                  : Radius.zero,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    fontSize: 11,
                    color: selected ? primary : Colors.grey,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
