import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/customer_card_access.dart';
import '../../../../controllers/customer_detail_controller.dart';
import '../../../../models/customer_product_rule_model.dart';
import '../../../../models/user_company_setting_model.dart';

/// FAZ 43 — müşteri kartındaki şirket bloğunun yeni satırları: 1C fiyat
/// listesi önerisi (K35.11), katalog modu (K35.8), özel ürünler özeti.
/// Görünüm kartın öteki satırlarıyla aynı (etiket · değer kutusu).

/// Etiket + değer kutusu (kartın `_satir` görünümü), içerik serbest.
class CardRuleRow extends StatelessWidget {
  const CardRuleRow({
    super.key,
    required this.label,
    required this.color,
    required this.child,
  });

  final String label;
  final Color color;
  final Widget child;

  /// Satır bundan darsa etiket üstte, değer altında (tam genişlik). Masaüstünde
  /// kart sayfanın üçte biri: ~1100 px ekranda ~270 px kalıyor ve yan yana
  /// 150 px etiket değere ~80 px bırakıp metni harf harf alt alta düşürüyordu.
  static const double _sideBySideMinWidth = 440;

  @override
  Widget build(BuildContext context) {
    // Etiket kırpılmaz, gerekirse alt satıra geçer: Rusça etiketler ("Разрешить
    // Заказ Без Склада", "Минимальная сумма заказа") 150 px'e sığmıyor, üç
    // noktayla kesilip hiçbir yerde tam okunamıyordu.
    final labelText = Text(label, style: Theme.of(context).textTheme.bodyMedium);
    Widget valueBox({double? width}) => TContainer(
          width: width,
          padding: EdgeInsets.symmetric(vertical: TSizes().sm, horizontal: TSizes().md),
          backgroundColor: color.withValues(alpha: 0.1),
          child: child,
        );

    return Padding(
      padding: EdgeInsets.only(bottom: TSizes().spaceBtwItems / 2),
      child: LayoutBuilder(builder: (context, constraints) {
        if (constraints.maxWidth < _sideBySideMinWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              labelText,
              SizedBox(height: TSizes().xs),
              valueBox(width: double.infinity),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 150, child: labelText),
            const Text(':'),
            SizedBox(width: TSizes().spaceBtwItems / 2),
            Expanded(child: valueBox()),
          ],
        );
      }),
    );
  }
}

/// Küçük eylem düğmesi (satırın içinde, sıkı).
Widget _action(
  BuildContext context, {
  required String label,
  required IconData icon,
  required VoidCallback? onPressed,
  bool emphasize = false,
}) {
  final style = TextButton.styleFrom(
    padding: EdgeInsets.symmetric(horizontal: TSizes().sm, vertical: 0),
    minimumSize: const Size(0, 32),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.compact,
  );
  if (emphasize) {
    return FilledButton.tonalIcon(
      style: FilledButton.styleFrom(
        padding: EdgeInsets.symmetric(horizontal: TSizes().sm, vertical: 0),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
    );
  }
  return TextButton.icon(
    style: style,
    onPressed: onPressed,
    icon: Icon(icon, size: 16),
    label: Text(label),
  );
}

String _date(DateTime? value) {
  if (value == null) return '';
  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year}';
}

// ─── 1C fiyat listesi önerisi ───────────────────────────────────────────────

/// "1C'deki fiyat tipi: KZ категория Дилер А — Uygula · Yok say · 1C'den yenile".
///
/// `pending` ve önerilen liste henüz atanmamışsa satır VURGULU ve "Uygula"
/// öne çıkar; liste zaten atanmışsa (`MatchesCurrent`) "Uygula" sade kalır.
class PriceSuggestionRow extends StatelessWidget {
  const PriceSuggestionRow({
    super.key,
    required this.controller,
    required this.erpSourceId,
    required this.erpSourceCode,
  });

  final CustomerDetailController controller;
  final String erpSourceId;
  final String erpSourceCode;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final theme = Theme.of(context);
      final small = theme.textTheme.bodySmall!;
      final loading = controller.priceSuggestionsLoading.value;
      final error = controller.priceSuggestionsError.value;
      final s = controller.suggestionFor(erpSourceId);
      final busy = controller.suggestionBusySourceId.value == erpSourceId;
      final anyBusy = controller.suggestionBusySourceId.value.isNotEmpty;
      final canEdit = CustomerCardAccess.canEdit(erpSourceId);

      // ── içerik ──
      Color color = TColors().darkGrey;
      final lines = <Widget>[];

      if (loading) {
        lines.add(Text(TTexts.loading.tr, style: small));
      } else if (error.isNotEmpty) {
        lines.add(Tooltip(
          message: error,
          child: Text(TTexts.priceSuggestionUnavailable.tr, style: small),
        ));
      } else if (s == null || !s.hasSuggestion) {
        lines.add(Text(TTexts.priceSuggestionNone.tr,
            style: theme.textTheme.titleSmall!.apply(color: color)));
      } else {
        if (s.needsAttention) {
          color = Colors.orange.shade800;
        } else if (s.isApplied || s.matchesCurrent) {
          color = Colors.green.shade700;
        }

        lines.add(Text(
          '${TTexts.priceSuggestionFrom1c.tr}: ${s.onecName ?? '—'}',
          style: theme.textTheme.titleSmall!.apply(color: color),
        ));

        if (s.priceCategoryId != null) {
          final name = s.priceCategoryName ?? s.priceCategoryCode ?? '';
          final code = s.priceCategoryCode;
          lines.add(Text(
            '→ ${code != null && code != name ? '$name · $code' : name}'
            '${s.priceCategoryCurrency != null ? ' (${s.priceCategoryCurrency})' : ''}',
            style: small,
          ));
        } else {
          lines.add(Text(TTexts.priceSuggestionNoMatch.tr,
              style: small.apply(color: Colors.red.shade700)));
        }
        if (s.priceCategoryActive == false) {
          lines.add(Text(TTexts.priceSuggestionInactiveList.tr,
              style: small.apply(color: Colors.red.shade700)));
        }

        final status = <String>[
          if (s.isPending) TTexts.priceSuggestionStatusPending.tr,
          if (s.isApplied) TTexts.priceSuggestionStatusApplied.tr,
          if (s.isDismissed) TTexts.priceSuggestionStatusDismissed.tr,
          if (s.matchesCurrent) TTexts.priceSuggestionMatchesCurrent.tr,
          if (s.fetchedAt != null)
            TTexts.priceSuggestionFetchedAt.trParams({'date': _date(s.fetchedAt)}),
        ];
        lines.add(Text(status.join(' · '), style: small));
      }

      // ── eylemler ──
      final actions = <Widget>[
        if (s != null && s.hasSuggestion)
          _action(
            context,
            label: TTexts.priceSuggestionApply.tr,
            icon: Iconsax.tick_circle,
            emphasize: s.needsAttention,
            onPressed: (canEdit && s.canApply && !anyBusy)
                ? () => _confirmApply(context, s)
                : null,
          ),
        if (s != null && s.isPending)
          _action(
            context,
            label: TTexts.priceSuggestionDismiss.tr,
            icon: Iconsax.close_circle,
            onPressed: (canEdit && !anyBusy) ? () => controller.dismissPriceSuggestion(s) : null,
          ),
        _action(
          context,
          label: TTexts.priceSuggestionRefresh.tr,
          icon: Iconsax.refresh,
          onPressed: (canEdit && !anyBusy && !loading)
              ? () => controller.refreshPriceSuggestion(erpSourceId, erpSourceCode)
              : null,
        ),
        if (busy)
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
      ];

      return CardRuleRow(
        label: TTexts.priceSuggestion.tr,
        color: color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...lines,
            SizedBox(height: TSizes().xs),
            Wrap(
              spacing: TSizes().xs,
              runSpacing: TSizes().xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
        ),
      );
    });
  }

  /// "Uygula" atamayı değiştirir (`manual`) — tek tıkla kaza olmasın diye onay.
  void _confirmApply(BuildContext context, UserPriceSuggestion s) {
    final current = s.currentPriceCategoryName ?? s.currentPriceCategoryCode;
    final target = s.priceCategoryName ?? s.priceCategoryCode ?? s.onecName ?? '';

    Get.defaultDialog(
      title: TTexts.priceSuggestionApplyTitle.tr,
      middleText: TTexts.priceSuggestionApplyConfirm.trParams({
        'company': s.erpSourceName.isNotEmpty ? s.erpSourceName : s.erpSourceCode,
        'current': current ?? TTexts.priceCategoryNotAssigned.tr,
        'target': target,
      }),
      textConfirm: TTexts.priceSuggestionApply.tr,
      textCancel: TTexts.cancel.tr,
      onConfirm: () {
        Get.back();
        controller.applyPriceSuggestion(s);
      },
    );
  }
}

// ─── Katalog modu ───────────────────────────────────────────────────────────

/// Katalog satırı: "Tüm ürünler" / "Yalnız seçilen ürünler · N".
/// `selected_only` turuncu; hiç "her zaman göster" yoksa kırmızı uyarı
/// (müşteri bu şirketin hiçbir ürününü görmez).
class CatalogModeRow extends StatelessWidget {
  const CatalogModeRow({super.key, required this.controller, required this.setting});

  final CustomerDetailController controller;
  final UserCompanySetting setting;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final theme = Theme.of(context);
      final block = controller.ruleBlockFor(setting.erpSourceId);
      final selectedOnly = setting.isSelectedOnly;
      final visible = block?.effectiveVisibleCount;

      Color color = TColors().darkGrey;
      String text = TTexts.catalogModeFull.tr;
      String? warning;

      if (selectedOnly) {
        color = Colors.orange.shade800;
        text = visible == null
            ? TTexts.catalogModeSelectedOnly.tr
            : '${TTexts.catalogModeSelectedOnly.tr} · ${TTexts.catalogModeVisibleCount.trParams({'count': '$visible'})}';
        if (visible == 0) {
          color = Colors.red.shade700;
          warning = TTexts.catalogModeNothingVisible.tr;
        }
      }

      return CardRuleRow(
        label: TTexts.catalogMode.tr,
        color: color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: theme.textTheme.titleMedium!.apply(color: color)),
            if (warning != null)
              Text(warning, style: theme.textTheme.bodySmall!.apply(color: color)),
          ],
        ),
      );
    });
  }
}

/// Düzenleme diyaloğundaki katalog modu alanı + canlı uyarı.
class CatalogModeField extends StatelessWidget {
  const CatalogModeField({
    super.key,
    required this.value,
    required this.block,
    required this.rulesUnknown,
    required this.onChanged,
  });

  final String value;
  final CustomerProductRuleCompany? block;

  /// Kurallar okunamadı (sayı bilinmiyor) — genel uyarı yazılır.
  final bool rulesUnknown;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final visible = block?.effectiveVisibleCount;
    String? warning;
    if (value == CatalogMode.selectedOnly) {
      warning = rulesUnknown || visible == null
          ? TTexts.catalogModeSelectedOnlyHint.tr
          : visible == 0
              ? TTexts.catalogModeNothingVisible.tr
              : TTexts.catalogModeVisibleCount.trParams({'count': '$visible'});
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: TTexts.catalogMode.tr,
            prefixIcon: const Icon(Iconsax.shop),
            helperText: TTexts.catalogModeHelper.tr,
            helperMaxLines: 3,
          ),
          items: [
            DropdownMenuItem(value: CatalogMode.full, child: Text(TTexts.catalogModeFull.tr)),
            DropdownMenuItem(
                value: CatalogMode.selectedOnly,
                child: Text(TTexts.catalogModeSelectedOnly.tr)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
        if (warning != null) ...[
          SizedBox(height: TSizes().xs),
          Text(
            warning,
            style: Theme.of(context).textTheme.bodySmall!.apply(
                  color: (visible == 0 && !rulesUnknown)
                      ? Colors.red.shade700
                      : Colors.orange.shade800,
                ),
          ),
        ],
      ],
    );
  }
}

// ─── Özel ürünler özeti ─────────────────────────────────────────────────────

/// "Özel ürünler: 12 kural · 3 özel fiyat · 2 gizli · 7 her zaman göster
/// [Yönet]". Kanal `script` değilse özel fiyatın bu şirkette girilemediği
/// bir kez yazılır (K35.15).
class SpecialProductsRow extends StatelessWidget {
  const SpecialProductsRow({super.key, required this.controller, required this.setting});

  final CustomerDetailController controller;
  final UserCompanySetting setting;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final theme = Theme.of(context);
      final small = theme.textTheme.bodySmall!;
      final loading = controller.productRulesLoading.value;
      final error = controller.productRulesError.value;
      final block = controller.ruleBlockFor(setting.erpSourceId);

      Color color = TColors().darkGrey;
      final lines = <Widget>[];

      if (loading) {
        lines.add(Text(TTexts.loading.tr, style: small));
      } else if (error.isNotEmpty || block == null) {
        lines.add(Tooltip(
          message: error,
          child: Text(TTexts.customerRulesUnavailable.tr, style: small),
        ));
      } else {
        if (block.ruleCount > 0) color = TColors().primary;
        final parts = <String>[
          TTexts.customerRulesCount.trParams({'count': '${block.ruleCount}'}),
          if (block.specialPriceCount > 0)
            TTexts.customerRulesSpecialCount.trParams({'count': '${block.specialPriceCount}'}),
          if (block.hiddenCount > 0)
            TTexts.customerRulesHiddenCount.trParams({'count': '${block.hiddenCount}'}),
          if (block.visibleCount > 0)
            TTexts.customerRulesVisibleCount.trParams({'count': '${block.visibleCount}'}),
        ];
        lines.add(Text(parts.join(' · '),
            style: theme.textTheme.titleSmall!.apply(color: color)));
        if (!block.specialPriceAllowed) {
          lines.add(Text(TTexts.customerRulesSpecialPriceLockedShort.tr,
              style: small.apply(color: TColors().darkGrey)));
        }
      }

      return CardRuleRow(
        label: TTexts.customerRulesTitle.tr,
        color: color,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: lines),
            ),
            SizedBox(width: TSizes().xs),
            // Görmek herkese açık; sayfada yazma ayrıca kilitli (K33.2).
            _action(
              context,
              label: TTexts.customerRulesManage.tr,
              icon: Iconsax.arrow_right_3,
              onPressed: (loading || block == null || setting.erpSourceCode.isEmpty)
                  ? null
                  : () => controller.openProductRules(setting.erpSourceCode),
            ),
          ],
        ),
      );
    });
  }
}
