import 'package:flutter/material.dart';
import 'package:t_utils/t_utils.dart';

import 'customer_company_settings.dart';
import 'customer_info.dart';
import 'customer_orders.dart';
import 'shipping_address.dart';

/// Müşteri kartının gövdesi (masaüstü ve tablet yerleşimi ortak).
///
/// İçerik alanı yeterince genişse iki sütun: solda müşteri bilgisi, adres ve
/// şirket ayarları; sağda (2 kat) siparişler. Dar alanda her şey alt alta
/// (mobil yerleşim gibi). Eskiden tablet de masaüstü gibi 1:2 bölüyordu:
/// 1100 px ekranda sol sütun ~280 px'e iniyor, başlıklar kesiliyor, değerler
/// harf harf alt alta düşüyor, sipariş tablosu taşıyordu.
class CustomerDetailsBody extends StatelessWidget {
  const CustomerDetailsBody({super.key});

  /// Bu genişliğin altında tek sütun: iki sütunda sol sütun ~370 px'in altına
  /// inmesin (Rusça etiketler ve sipariş tablosu ancak böyle sığıyor).
  static const double _twoColumnMinWidth = 1150;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final gap = TSizes().spaceBtwSections;

      if (constraints.maxWidth < _twoColumnMinWidth) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CustomerInfo(),
            SizedBox(height: gap),
            const ShippingAddress(),
            SizedBox(height: gap),
            // Şirket başına ayarlanabilen HER ŞEY tek kartta:
            // fiyat listesi, kredi, stoksuz sipariş, minimum tutar.
            const CustomerCompanySettings(),
            SizedBox(height: gap),
            const CustomerOrders(),
          ],
        );
      }

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: [
                const CustomerInfo(),
                SizedBox(height: gap),
                const ShippingAddress(),
                SizedBox(height: gap),
                const CustomerCompanySettings(),
              ],
            ),
          ),
          SizedBox(width: gap),
          const Expanded(flex: 2, child: CustomerOrders()),
        ],
      );
    });
  }
}
