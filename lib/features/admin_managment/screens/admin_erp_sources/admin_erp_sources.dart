import 'package:flutter/material.dart';

import '../../../../common/widgets/layouts/templates/site_layout.dart';
import 'layouts/desktop.dart';
import 'layouts/mobile.dart';

/// **Yönetici ↔ şirket ataması** ekranı (Faz 23).
///
/// Çağırdığı uçlar (tamamı `superAdmin` — Faz 18):
/// - `GET /api/admin-users`
/// - `PUT /api/admin-users/{userId}/erp-sources`
///
/// Bu ekran olmadan `admin` rolündeki hiçbir hesap panelde bir şey göremez
/// (karar K4: atamasız admin = boş panel).
class AdminErpSourcesScreen extends StatelessWidget {
  const AdminErpSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TSiteTemplate(
      desktop: AdminErpSourcesDesktopScreen(),
      mobile: AdminErpSourcesMobileScreen(),
    );
  }
}
