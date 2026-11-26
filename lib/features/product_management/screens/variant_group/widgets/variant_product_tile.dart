import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../common/widgets/images/network_thumb.dart';
import '../../../../../utils/constants/image_strings.dart';
import '../../../models/variant_group_model.dart';

/// A single selectable product row, shared by the search results and the
/// suggested-variants list in the picker dialogs.
class VariantProductTile extends StatelessWidget {
  const VariantProductTile({
    super.key,
    required this.product,
    required this.selected,
    required this.onTap,
  });

  final VariantProductPickModel product;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: TContainer(
        backgroundColor: selected ? TColors().lightBackground : TColors().grey,
        padding: const EdgeInsets.all(0),
        child: ListTile(
          leading: (product.mainImage ?? '').isNotEmpty
              ? TNetworkThumb(url: product.mainImage!, width: 40, height: 40)
              : const TImage(
                  width: 40,
                  height: 40,
                  image: TImages.defaultImage,
                  imageType: ImageType.asset),
          title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          // FAZ 37 — satış birimi adı SKU'nun yanında: ambalajlar ayırt edilsin.
          subtitle: _subtitle(),
          trailing: selected
              ? Icon(CupertinoIcons.checkmark_circle_fill, color: TColors().primary)
              : const Icon(CupertinoIcons.circle),
        ),
      ),
    );
  }

  Widget? _subtitle() {
    final parts = [
      if ((product.sku ?? '').isNotEmpty) product.sku!,
      if ((product.salesUnitName ?? '').isNotEmpty) product.salesUnitName!,
    ];
    return parts.isEmpty
        ? null
        : Text(parts.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis);
  }
}
