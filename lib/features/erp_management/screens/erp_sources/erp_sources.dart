import 'package:flutter/material.dart';

import '../../../../common/widgets/layouts/templates/site_layout.dart';
import 'layouts/desktop.dart';
import 'layouts/mobile.dart';

/// Şirketler (1C bağlantıları) ekranı.
///
/// Çağırdığı uçlar:
/// - `GET /api/erp-sources`, `PUT /api/erp-sources/{id}`
/// - `GET /api/erp-sources/{id}/price-categories` (varsayılan liste seçeneği)
/// - `POST /api/erp-sources/{id}/price-categories/sync` ("1C'den tazele")
/// - `GET /api/sync-runs/latest`, `POST /api/erp-sources/{id}/sync` (Faz 9)
/// - `GET` · `PUT /api/settings` (iki genel anahtar)
class ErpSourcesScreen extends StatelessWidget {
  const ErpSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TSiteTemplate(
      desktop: ErpSourcesDesktopScreen(),
      mobile: ErpSourcesMobileScreen(),
    );
  }
}
