import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../utils/constants/text_strings.dart';

class TDashboardCard extends StatelessWidget {
  const TDashboardCard({
    super.key,
    required this.title,
    required this.subTitle,
    required this.stats,
    this.icon = Iconsax.arrow_up_3,
    this.color,
    this.onTap,
    required this.headingIcon,
    required this.headingIconColor,
    required this.headingIconBgColor,
    this.comparedTo = '',
    // Faz 24 — bağlam etiketi: hangi şirketin, hangi dönemin sayısı
    // ("Fores — bu yıl"). Boş bırakılırsa satır hiç çizilmez.
    this.contextLabel = '',
    // Kept for backward compat but ignored — use BuildContext from build()
    @Deprecated('Pass nothing; BuildContext is obtained internally') BuildContext? context,
  });

  final String title, subTitle, comparedTo, contextLabel;
  final IconData icon, headingIcon;
  final Color? color, headingIconColor, headingIconBgColor;
  final String stats;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    return TContainer(
      onTap: onTap,
      padding: EdgeInsets.all(TSizes().md),
      child: Column(
        children: [
          /// Heading
          TTextWithIcon(
            text: title,
            icon: headingIcon,
            color: headingIconColor,
            backgroundColor: headingIconBgColor,
            textStyle: Theme.of(context).textTheme.headlineSmall,
          ),

          /// Faz 24 — bağlam etiketi. Sayının kime ait olduğunu kartın
          /// kendisinde yazmak, "bu ciro benim mi, herkesin mi?" sorusunu
          /// ekranda bırakmıyor.
          if (contextLabel.isNotEmpty) ...[
            SizedBox(height: TSizes().xs),
            SizedBox(
              width: double.infinity,
              child: Text(
                contextLabel,
                style: Theme.of(context).textTheme.labelMedium!.apply(
                      color: Theme.of(context).textTheme.labelMedium?.color?.withValues(alpha: 0.7),
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          SizedBox(height: TSizes().spaceBtwSections),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  subTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              /// Right Side Stats
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: color, size: TSizes().iconSm),
                      Text(
                        '$stats%',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge!
                            .apply(color: color, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  SizedBox(
                    width: 135,
                    child: Text(
                      comparedTo.isEmpty ? '' : '${TTexts.comparedTo.tr} $comparedTo',
                      style: Theme.of(context).textTheme.labelMedium,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
