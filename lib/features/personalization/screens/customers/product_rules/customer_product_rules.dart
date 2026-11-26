import 'package:flutter/material.dart';

import '../../../../../common/widgets/layouts/templates/site_layout.dart';
import 'layouts/desktop.dart';

/// FAZ 43 — müşterinin "özel ürünleri": müşteri × ürün kuralları (özel fiyat,
/// görünürlük, not), şirket başına. Müşteri kartındaki "Özel ürünler →
/// Yönet" ile açılır (`/customers/product-rules?id=…&erpSource=…`).
///
/// Masaüstü düzeni dar ekranda da kullanılır (araç çubuğu `Wrap`, tablo
/// yatay kayar) — öneriler ekranıyla aynı karar.
class CustomerProductRulesScreen extends StatelessWidget {
  const CustomerProductRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TSiteTemplate(desktop: CustomerProductRulesDesktopScreen());
  }
}
