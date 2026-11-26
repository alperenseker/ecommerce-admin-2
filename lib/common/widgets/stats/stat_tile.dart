import 'package:flutter/material.dart';
import 'package:t_utils/t_utils.dart';

/// Küçük sayı kutusu: kalın sayı + altında etiket.
///
/// Excel penceresinin önizleme sayılarıyla (`_Stat`) aynı görünüm; FAZ 46'nın
/// toplu açma önizlemesi ve şirket kartındaki stok deposu önizlemesi bunu
/// kullanıyor.
class TStatTile extends StatelessWidget {
  const TStatTile({
    super.key,
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final int value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = color ?? theme.textTheme.bodyLarge?.color;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: TSizes().md,
        vertical: TSizes().sm,
      ),
      decoration: BoxDecoration(
        color: (color ?? Colors.grey).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(TSizes().cardRadiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: theme.textTheme.titleMedium
                ?.copyWith(color: tone, fontWeight: FontWeight.bold),
          ),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
