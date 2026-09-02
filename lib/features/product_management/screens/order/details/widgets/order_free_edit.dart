import 'dart:convert';
import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';

import 'package:cwt_ecommerce_admin_panel/data/repositories/order/api_order_repository.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/currency.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../data/repositories/products/products_repository.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../models/product_model.dart';
import '../../../../controllers/order/order_detail_controller.dart';

/// Sadece "pending" statüsündeki siparişlerde gösterilir.
/// Items, shipping cost, discount ve admin note alanlarını düzenlemeye izin verir.
class OrderFreeEditWidget extends StatelessWidget {
  const OrderFreeEditWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrderDetailController.instance;

    return Obx(() {
      final isPending =
          (controller.order.value.orderStatus ?? '').toLowerCase() == 'pending';

      if (!isPending) return const SizedBox.shrink();

      return TContainer(
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Başlık
            Row(
              children: [
                Expanded(
                  child: TTextWithIcon(
                    text: 'Edit Order',
                    icon: Iconsax.edit,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.orange.shade300),
                  ),
                  child: Text(
                    'PENDING',
                    style: TextStyle(
                      color: Colors.orange.shade700,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: TSizes().spaceBtwSections),

            // Edit Button → opens bottom sheet / dialog
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showEditDialog(context, controller),
                icon: const Icon(Iconsax.edit_2, size: 18),
                label: Text(TTexts.editItemsAndTotals.tr),
              ),
            ),
          ],
        ),
      );
    });
  }

  void _showEditDialog(
      BuildContext context, OrderDetailController controller) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FreeEditDialog(controller: controller),
    );
  }
}

// ─── Dialog ──────────────────────────────────────────────────────────────────

class _FreeEditDialog extends StatefulWidget {
  final OrderDetailController controller;

  const _FreeEditDialog({required this.controller});

  @override
  State<_FreeEditDialog> createState() => _FreeEditDialogState();
}

class _FreeEditDialogState extends State<_FreeEditDialog> {
  late List<_EditableItem> _items;

  final _shippingCtrl = TextEditingController();
  final _discountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _autoRecalculate = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final order = widget.controller.order.value;

    // Mevcut items'ı düzenlenebilir listeye çevir
    _items = order.items.map((item) {
      Map<String, dynamic> snapshot = {};
      try {
        snapshot = jsonDecode(item.productSnapshot);
      } catch (_) {}

      return _EditableItem(
        productId: item.productId ?? '',
        erpProductId: item.erpProductId ?? '',
        productSnapshot: item.productSnapshot,
        productName:
            snapshot['name'] ?? snapshot['title'] ?? 'Unknown Product',
        qtyCtrl:
            TextEditingController(text: item.quantity.toString()),
        unitPriceCtrl: TextEditingController(
            text: _rawNumber(item.unitPrice)),
        vatRateCtrl:
            TextEditingController(text: item.vatRate),
      );
    }).toList();

    _shippingCtrl.text = _rawNumber(order.shippingCost);
    _discountCtrl.text = _rawNumber(order.discountAmount);
    _noteCtrl.text = order.adminNote ?? '';
  }

  @override
  void dispose() {
    _shippingCtrl.dispose();
    _discountCtrl.dispose();
    _noteCtrl.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  String _rawNumber(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toString();

  // Anlık hesaplama
  double get _subtotal => _items.fold(0, (sum, item) {
        final qty = int.tryParse(item.qtyCtrl.text) ?? 0;
        final price = double.tryParse(item.unitPriceCtrl.text) ?? 0;
        return sum + qty * price;
      });

  double get _totalVat => _items.fold(0, (sum, item) {
        final qty = int.tryParse(item.qtyCtrl.text) ?? 0;
        final price = double.tryParse(item.unitPriceCtrl.text) ?? 0;
        final rate =
            double.tryParse(item.vatRateCtrl.text) ?? 0;
        final lineTotal = qty * price;
        return sum + lineTotal * rate / 100;
      });

  double get _shipping =>
      double.tryParse(_shippingCtrl.text) ?? 0;

  double get _discount =>
      double.tryParse(_discountCtrl.text) ?? 0;

  double get _total => _subtotal + _shipping - _discount;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(context),
            Flexible(child: _buildBody()),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          const Icon(Iconsax.edit_2, size: 22),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Edit Order',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          GestureDetector(
            onTap: _isSaving ? null : () => Navigator.of(context).pop(),
            child: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Items Section ──────────────────────────────────────────────
          Row(
            children: [
              Text(TTexts.orderItems.tr,
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 15)),
              const Spacer(),
              // Faz 22 — ürün seçici YALNIZ siparişin şirketinin ürünlerini
              // listeler. Kural sunucuda da var (Faz 17: yabancı şirketin
              // ürünü olan istek tamamen reddediliyor); buradaki eleme
              // kullanıcıyı reddedilecek bir seçimden korumak içindir.
              TextButton.icon(
                // Şirketsiz (eski) siparişte seçilecek katalog yok: düğme kapalı,
                // kalem elle eklenir.
                onPressed: (_isSaving || _orderErpSource == null)
                    ? null
                    : () => _pickProduct(context),
                icon: const Icon(Iconsax.search_normal_1, size: 16),
                label: Text(TTexts.selectProduct.tr),
              ),
              TextButton.icon(
                onPressed: _isSaving ? null : _addItem,
                icon: const Icon(Iconsax.add, size: 16),
                label: Text(TTexts.addItem.tr),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // Hangi şirketin ürünleri eklenebilir — seçiciyi açmadan da görünsün.
          Builder(builder: (context) {
            final code = _orderErpSource;
            final label = code == null
                ? TTexts.productPickerNoCompany.tr
                : TTexts.productPickerCompanyNote.trParams({
                    'company': AppScopeController.instance.sourceName(code),
                  });
            return Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            );
          }),
          const SizedBox(height: 12),

          // Sütun başlıkları
          _ItemHeader(),
          const SizedBox(height: 8),

          // Item satırları
          StatefulBuilder(
            builder: (ctx, setInner) {
              return Column(
                children: [
                  for (int i = 0; i < _items.length; i++)
                    _ItemRow(
                      key: ValueKey(i),
                      item: _items[i],
                      onRemove: _items.length > 1
                          ? () {
                              setState(() => _items.removeAt(i));
                            }
                          : null,
                      onChanged: () => setState(() {}),
                    ),
                ],
              );
            },
          ),

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),

          // ── Totals Section ─────────────────────────────────────────────
          Text(TTexts.totals.tr,
              style:
                  TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _NumField(
                  label: 'Shipping Cost',
                  controller: _shippingCtrl,
                  prefix: AppCurrency.symbol,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NumField(
                  label: 'Discount Amount',
                  controller: _discountCtrl,
                  prefix: AppCurrency.symbol,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Auto-recalculate toggle
          Row(
            children: [
              Switch(
                value: _autoRecalculate,
                onChanged: (v) => setState(() => _autoRecalculate = v),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Auto-recalculate totals from items',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Canlı özet
          _TotalSummary(
            subtotal: _subtotal,
            totalVat: _totalVat,
            shipping: _shipping,
            discount: _discount,
            total: _total,
          ),

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),

          // ── Admin Note ─────────────────────────────────────────────────
          Text(TTexts.adminNote.tr,
              style:
                  TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 8),
          TextFormField(
            controller: _noteCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Internal note about this edit…',
              prefixIcon: Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: Icon(Iconsax.note_1, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed:
                _isSaving ? null : () => Navigator.of(context).pop(),
            child: Text(TTexts.cancel.tr),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: _isSaving ? null : () => _save(context),
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Iconsax.tick_circle, size: 18),
            label: Text(_isSaving ? 'Saving…' : 'Save Changes'),
          ),
        ],
      ),
    );
  }

  // ── Actions ─────────────────────────────────────────────────────────────

  /// Siparişin şirketi (kod ya da kimlik). Eski (`is_legacy`) siparişte
  /// **null** — o zaman ürün seçici kapalı, elle satır girilebiliyor.
  String? get _orderErpSource {
    final order = widget.controller.order.value;
    final code = order.erpSourceCode ?? order.erpSourceId;
    return (code == null || code.isEmpty) ? null : code;
  }

  /// Boş satır: 1C kodu elle girilecek kalemler için (eski davranış).
  void _addItem() {
    setState(() {
      _items.add(_EditableItem(
        productId: '',
        erpProductId: '',
        productSnapshot: '{}',
        productName: TTexts.manualItem.tr,
        qtyCtrl: TextEditingController(text: '1'),
        unitPriceCtrl: TextEditingController(text: '0'),
        vatRateCtrl: TextEditingController(text: '12'),
      ));
    });
  }

  /// Ürün seçici — yalnız siparişin şirketinin ürünleri (Faz 22).
  Future<void> _pickProduct(BuildContext context) async {
    final erpSource = _orderErpSource;
    if (erpSource == null) {
      TLoaders.warningSnackBar(
        title: TTexts.ohSnap.tr,
        message: TTexts.productPickerNoCompany.tr,
      );
      return;
    }

    final product = await showDialog<ProductModel>(
      context: context,
      builder: (_) => _ProductPickerDialog(
        erpSource: erpSource,
        customerId: widget.controller.order.value.userId,
      ),
    );

    if (product == null) return;

    setState(() {
      _items.add(_EditableItem(
        productId: product.id,
        erpProductId: product.erpProductId ?? '',
        // Kalem anlık görüntüsü: sipariş sonradan değişse bile ne satıldığı
        // okunabilsin diye API'ye böyle gidiyor.
        productSnapshot: jsonEncode({
          'name': product.title,
          'sku': product.sku ?? '',
          'image': product.thumbnail ?? '',
          'erpProductId': product.erpProductId ?? '',
        }),
        productName: product.title,
        qtyCtrl: TextEditingController(text: '1'),
        unitPriceCtrl: TextEditingController(text: _rawNumber(product.price)),
        vatRateCtrl: TextEditingController(
            text: (product.vatRate ?? '12').toString()),
      ));
    });
  }

  Future<void> _save(BuildContext context) async {
    // Validasyon
    for (final item in _items) {
      if ((int.tryParse(item.qtyCtrl.text) ?? 0) <= 0) {
        TLoaders.warningSnackBar(
          title: 'Validation Error',
          message: 'Quantity must be greater than 0 for all items.',
        );
        return;
      }
    }

    setState(() => _isSaving = true);

    // _EditableItem'ları FreeEditOrderItem'a çevir
    final editedItems = _items.map((item) {
      final qty = int.tryParse(item.qtyCtrl.text) ?? 1;
      final price = double.tryParse(item.unitPriceCtrl.text) ?? 0;
      final vatRate = item.vatRateCtrl.text;
      final rate = double.tryParse(vatRate) ?? 0;
      final lineTotal = qty * price;
      final lineVat = lineTotal * rate / 100;

      return FreeEditOrderItem(
        productId: item.productId.isNotEmpty ? item.productId : null,
        erpProductId:
            item.erpProductId.isNotEmpty ? item.erpProductId : null,
        productSnapshot: item.productSnapshot,
        quantity: qty,
        unitPrice: price,
        vatRate: vatRate,
        totalPrice: lineTotal,
        totalVat: lineVat,
      );
    }).toList();

    await widget.controller.freeEditOrder(
      editedItems: editedItems,
      shippingCost: double.tryParse(_shippingCtrl.text),
      discountAmount: double.tryParse(_discountCtrl.text),
      adminNote:
          _noteCtrl.text.trim().isNotEmpty ? _noteCtrl.text.trim() : null,
      autoRecalculate: _autoRecalculate,
    );

    setState(() => _isSaving = false);

    if (context.mounted) Navigator.of(context).pop();
  }
}

// ─── Editable Item Model ──────────────────────────────────────────────────────

class _EditableItem {
  final String productId;
  final String erpProductId;
  String productSnapshot;
  String productName;
  final TextEditingController qtyCtrl;
  final TextEditingController unitPriceCtrl;
  final TextEditingController vatRateCtrl;

  _EditableItem({
    required this.productId,
    required this.erpProductId,
    required this.productSnapshot,
    required this.productName,
    required this.qtyCtrl,
    required this.unitPriceCtrl,
    required this.vatRateCtrl,
  });

  void dispose() {
    qtyCtrl.dispose();
    unitPriceCtrl.dispose();
    vatRateCtrl.dispose();
  }
}

// ─── Item Header ─────────────────────────────────────────────────────────────

class _ItemHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const labelStyle =
        TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.grey);
    return Row(
      children: [
        Expanded(
            flex: 3,
            child: Text(TTexts.product.tr, style: labelStyle)),
        SizedBox(
            width: 70,
            child: Text(TTexts.qty.tr, style: labelStyle, textAlign: TextAlign.center)),
        SizedBox(
            width: 110,
            child:
                Text(TTexts.unitPrice.tr, style: labelStyle, textAlign: TextAlign.center)),
        SizedBox(
            width: 70,
            child: Text(TTexts.vatPercent.tr, style: labelStyle, textAlign: TextAlign.center)),
        SizedBox(
            width: 110,
            child: Text(TTexts.total.tr, style: labelStyle, textAlign: TextAlign.right)),
        const SizedBox(width: 36), // remove button space
      ],
    );
  }
}

// ─── Item Row ─────────────────────────────────────────────────────────────────

class _ItemRow extends StatelessWidget {
  final _EditableItem item;
  final VoidCallback? onRemove;
  final VoidCallback onChanged;

  const _ItemRow({
    super.key,
    required this.item,
    required this.onRemove,
    required this.onChanged,
  });

  double get _lineTotal {
    final qty = int.tryParse(item.qtyCtrl.text) ?? 0;
    final price = double.tryParse(item.unitPriceCtrl.text) ?? 0;
    return qty * price;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Product name (read-only, from snapshot)
          Expanded(
            flex: 3,
            child: Text(
              item.productName,
              style: const TextStyle(fontSize: 13),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),

          // Qty
          SizedBox(
            width: 70,
            child: _NumField(
              controller: item.qtyCtrl,
              isInt: true,
              onChanged: (_) => onChanged(),
              compact: true,
            ),
          ),

          const SizedBox(width: 4),

          // Unit Price
          SizedBox(
            width: 106,
            child: _NumField(
              controller: item.unitPriceCtrl,
              onChanged: (_) => onChanged(),
              compact: true,
            ),
          ),

          const SizedBox(width: 4),

          // VAT %
          SizedBox(
            width: 66,
            child: _NumField(
              controller: item.vatRateCtrl,
              onChanged: (_) => onChanged(),
              compact: true,
              suffix: '%',
            ),
          ),

          const SizedBox(width: 4),

          // Total (read-only)
          SizedBox(
            width: 106,
            child: Text(
              AppCurrency.format(_lineTotal),
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13),
              textAlign: TextAlign.right,
            ),
          ),

          // Remove
          SizedBox(
            width: 36,
            child: IconButton(
              onPressed: onRemove,
              icon: Icon(
                Iconsax.trash,
                size: 16,
                color: onRemove != null
                    ? Colors.red.shade400
                    : Colors.grey.shade300,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Total Summary ────────────────────────────────────────────────────────────

class _TotalSummary extends StatelessWidget {
  final double subtotal;
  final double totalVat;
  final double shipping;
  final double discount;
  final double total;

  const _TotalSummary({
    required this.subtotal,
    required this.totalVat,
    required this.shipping,
    required this.discount,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _row(context, 'Subtotal', subtotal),
          if (totalVat > 0) ...[
            const SizedBox(height: 6),
            _row(context, 'VAT', totalVat),
          ],
          const SizedBox(height: 6),
          _row(context, 'Shipping', shipping),
          if (discount > 0) ...[
            const SizedBox(height: 6),
            _row(context, 'Discount', -discount, color: Colors.green.shade700),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(TTexts.total.tr,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              Text(
                AppCurrency.format(total),
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, double value,
      {Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                color: Colors.grey.shade700, fontSize: 13)),
        Text(
          AppCurrency.format(value),
          style: TextStyle(
            fontSize: 13,
            color: color ?? Colors.grey.shade800,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ─── Numeric Text Field ───────────────────────────────────────────────────────

class _NumField extends StatelessWidget {
  final TextEditingController controller;
  final String? label;
  final String? prefix;
  final String? suffix;
  final bool isInt;
  final bool compact;
  final ValueChanged<String>? onChanged;

  const _NumField({
    required this.controller,
    this.label,
    this.prefix,
    this.suffix,
    this.isInt = false,
    this.compact = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType:
          TextInputType.numberWithOptions(decimal: !isInt),
      inputFormatters: [
        if (isInt)
          FilteringTextInputFormatter.digitsOnly
        else
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      onChanged: onChanged,
      style: const TextStyle(fontSize: 13),
      decoration: compact
          ? InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              border: const OutlineInputBorder(),
              suffixText: suffix,
              prefixText: prefix,
            )
          : InputDecoration(
              labelText: label,
              isDense: true,
              prefixText: prefix,
              suffixText: suffix,
            ),
    );
  }
}

// ─── Ürün Seçici (Faz 22) ────────────────────────────────────────────────────

/// Siparişe kalem eklerken kullanılan ürün seçici.
///
/// **Yalnız siparişin şirketinin ürünlerini** gösterir: arama çağrısına
/// `erpSource` gidiyor ve sunucu hem şirketi hem adminin kapsamını uyguluyor
/// (kapsam dışı şirket → 404). Panelde elemek güvenlik değildir; asıl kural
/// `edit-free` ucunda: yabancı şirketin ürünü olan istek tamamen reddediliyor
/// (Faz 17).
class _ProductPickerDialog extends StatefulWidget {
  const _ProductPickerDialog({required this.erpSource, required this.customerId});

  /// Siparişin şirketi — kod ya da kimlik olabilir, API ikisini de tanıyor.
  final String erpSource;

  /// Siparişin müşterisi: fiyat onun fiyat listesine göre çözülsün.
  final String customerId;

  @override
  State<_ProductPickerDialog> createState() => _ProductPickerDialogState();
}

class _ProductPickerDialogState extends State<_ProductPickerDialog> {
  final _searchCtrl = TextEditingController();
  final _repository = Get.find<ProductRepository>();

  List<ProductModel> _results = const [];
  bool _loading = false;
  String? _error;

  /// Aramayı her tuşta değil, yazma durunca çalıştırmak için kullanılan damga.
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    final requestId = ++_requestId;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final list = await _repository.searchProductsByErpSource(
        query.trim(),
        widget.erpSource,
        userId: widget.customerId,
      );

      // Yazmaya devam edildiyse eski cevabı ekrana basma.
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _results = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = e.toString();
        _results = const [];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final companyName = AppScopeController.instance.sourceName(widget.erpSource);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                children: [
                  const Icon(Iconsax.box, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(TTexts.selectProduct.tr,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        Text(
                          TTexts.productPickerCompanyNote
                              .trParams({'company': companyName}),
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: TTexts.productSearchHint.tr,
                  prefixIcon: const Icon(Iconsax.search_normal_1, size: 18),
                ),
                onSubmitted: _search,
                onChanged: (value) async {
                  // Basit gecikme: 400 ms yazılmazsa arama koşar.
                  final typed = value;
                  await Future<void>.delayed(const Duration(milliseconds: 400));
                  if (!mounted || _searchCtrl.text != typed) return;
                  await _search(typed);
                },
              ),
            ),
            Flexible(child: _buildResults(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(_error!, textAlign: TextAlign.center),
      );
    }

    if (_results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(TTexts.productPickerNoResults.tr,
            textAlign: TextAlign.center),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: _results.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade200),
      itemBuilder: (context, index) {
        final product = _results[index];
        final subtitle = [
          if ((product.sku ?? '').isNotEmpty) product.sku!,
          if ((product.erpProductId ?? '').isNotEmpty) product.erpProductId!,
        ].join(' · ');

        return ListTile(
          dense: true,
          title: Text(product.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: subtitle.isEmpty ? null : Text(subtitle),
          trailing: Text(AppCurrency.format(product.price),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          onTap: () => Navigator.of(context).pop(product),
        );
      },
    );
  }
}
