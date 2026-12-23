import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../models/bulk_sale_model.dart';

/// Ürünün gruptaki adedi. +/- düğmeleri ürünün satış kuralına (en az / adım)
/// uyan adetler arasında gezer; elle yazılan geçersiz adet kırmızı görünür ve
/// grup o hâliyle kaydedilmez.
class BulkQuantityField extends StatefulWidget {
  const BulkQuantityField({super.key, required this.item, required this.onChanged});

  final BulkSaleItemModel item;

  /// `null` = salt okunur.
  final ValueChanged<int>? onChanged;

  @override
  State<BulkQuantityField> createState() => _BulkQuantityFieldState();
}

class _BulkQuantityFieldState extends State<BulkQuantityField> {
  late final _text = TextEditingController(text: '${widget.item.quantity}');

  int get _typed => int.tryParse(_text.text) ?? 0;

  @override
  void didUpdateWidget(BulkQuantityField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Yazarken imleç kaymasın diye yalnız değer dışarıdan değiştiyse yenilenir.
    if (widget.item.quantity != _typed) _text.text = '${widget.item.quantity}';
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final onChanged = widget.onChanged;
    final errorColor = Theme.of(context).colorScheme.error;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.remove),
          onPressed: onChanged == null || item.quantity <= item.minQty
              ? null
              : () => onChanged(item.previousQuantity),
        ),
        SizedBox(
          width: 84,
          child: TextField(
            controller: _text,
            enabled: onChanged != null,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: item.hasValidQuantity ? null : TextStyle(color: errorColor),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
              enabledBorder: item.hasValidQuantity
                  ? null
                  : OutlineInputBorder(borderSide: BorderSide(color: errorColor)),
            ),
            onChanged: (_) => onChanged?.call(_typed),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: onChanged == null ? null : () => onChanged(item.nextQuantity),
        ),
      ],
    );
  }
}
