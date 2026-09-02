import 'package:flutter/material.dart';

import '../../../../common/widgets/layouts/templates/site_layout.dart';
import 'layouts/desktop.dart';
import 'layouts/mobile.dart';

/// Fiyat listeleri ekranı — seçili şirketin 1C fiyat tipleri.
///
/// Çağırdığı uçlar:
/// - `GET /api/erp-sources` (şirket seçici)
/// - `GET /api/erp-sources/{id}/price-categories?includeInactive=true`
/// - `PUT /api/price-categories/{id}` (görünen ad, görünürlük, sıra)
/// - `POST /api/erp-sources/{id}/price-categories/sync` ("1C'den tazele")
class PriceCategoriesScreen extends StatelessWidget {
  const PriceCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TSiteTemplate(
      desktop: PriceCategoriesDesktopScreen(),
      mobile: PriceCategoriesMobileScreen(),
    );
  }
}
