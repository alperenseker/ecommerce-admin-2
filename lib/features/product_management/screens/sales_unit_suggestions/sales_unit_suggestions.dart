import 'package:flutter/material.dart';

import '../../../../common/widgets/layouts/templates/site_layout.dart';
import 'layouts/desktop.dart';

/// FAZ 37 — addan satış birimi önerileri (ürün yönetimi altında).
/// Masaüstü düzeni dar ekranda da kullanılır (araç çubuğu `Wrap`, tablo
/// yatay kayar).
class SalesUnitSuggestionsScreen extends StatelessWidget {
  const SalesUnitSuggestionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TSiteTemplate(desktop: SalesUnitSuggestionsDesktopScreen());
  }
}
