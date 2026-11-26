import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/utils/constants/sizes.dart';

import '../../../../../../utils/constants/image_strings.dart';

import '../../../../../../utils/constants/text_strings.dart';

class TLoginHeader extends StatelessWidget {
  const TLoginHeader({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sieger (K2.14): iki logo yan yana. Yalnız yükseklik veriliyor; genişlik
          // oranla gelir (~250 px), dar ekranda Image kendini sütuna sığdırır.
          const Image(height: 80, image: AssetImage(TImages.siegerLogos)),
          SizedBox(height: TSizes().spaceBtwSections),
          Text(TTexts.loginTitle.tr, style: Theme.of(context).textTheme.headlineMedium),
          SizedBox(height: TSizes().sm),
          Text(TTexts.loginSubTitle.tr, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
