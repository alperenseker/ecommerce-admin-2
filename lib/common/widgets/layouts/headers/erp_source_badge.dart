import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../features/erp_management/controllers/app_scope_controller.dart';
import '../../../../features/erp_management/models/erp_source_model.dart';
import '../../../../utils/constants/text_strings.dart';

/// Üst çubuktaki **şirket rozeti** (Faz 22).
///
/// - tek şirketli `admin` → şirket adı, **salt gösterim**;
/// - ataması olmayan `admin` → uyarı rozeti (boş panelin sebebi görünsün);
/// - `superAdmin` → açılır liste ("Tüm şirketler" + şirketler).
///
/// ⚠️ Buradaki seçim bir **filtredir, yetki değildir**. Kapsam sunucuda
/// uygulanıyor (Faz 18): superAdmin "Tüm şirketler"e döndüğünde her şeyi
/// görür çünkü rolü öyle diyor, panel öyle dediği için değil.
class ErpSourceBadge extends StatelessWidget {
  const ErpSourceBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScopeController.instance;

    return Obx(() {
      if (!scope.loaded.value) return const SizedBox.shrink();

      if (scope.loadError.value.isNotEmpty) {
        return _StaticBadge(
          label: TTexts.scopeSourcesUnavailable.tr,
          color: Colors.orange.shade700,
          icon: Icons.warning_amber_rounded,
        );
      }

      if (scope.hasNoAssignment) {
        return _StaticBadge(
          label: TTexts.scopeNoAssignmentShort.tr,
          color: Colors.orange.shade700,
          icon: Icons.warning_amber_rounded,
          tooltip: TTexts.scopeNoAssignment.tr,
        );
      }

      if (!scope.showSelector) {
        // Tek şirketli admin (ve tek şirketli superAdmin): salt gösterim.
        if (scope.sources.isEmpty) return const SizedBox.shrink();
        final source = scope.sources.first;
        return _StaticBadge(
          label: source.displayName,
          color: scope.sourceColor(source.id),
          icon: Icons.apartment,
        );
      }

      return _SourceSelector(scope: scope);
    });
  }
}

class _StaticBadge extends StatelessWidget {
  const _StaticBadge({
    required this.label,
    required this.color,
    required this.icon,
    this.tooltip,
  });

  final String label;
  final Color color;
  final IconData icon;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(TSizes().borderRadiusMd),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(right: TSizes().spaceBtwItems),
      child: tooltip == null ? badge : Tooltip(message: tooltip!, child: badge),
    );
  }
}

class _SourceSelector extends StatelessWidget {
  const _SourceSelector({required this.scope});

  final AppScopeController scope;

  // Kendi Obx'i var: seçim değişince rozetin etiketi/rengi burada
  // yenilenmeli. Üstteki Obx bu widget'ın build'ini izlemiyor.
  @override
  Widget build(BuildContext context) => Obx(() => _build(context));

  Widget _build(BuildContext context) {
    final selectedId = scope.selectedSourceId.value;
    final label = selectedId == null
        ? TTexts.scopeAllCompanies.tr
        : scope.sourceName(selectedId);
    final color = selectedId == null
        ? TColors().primary
        : scope.sourceColor(selectedId);

    return Padding(
      padding: EdgeInsets.only(right: TSizes().spaceBtwItems),
      child: PopupMenuButton<String>(
        tooltip: TTexts.scopeCompany.tr,
        // "Tüm şirketler" için ayrı bir değer taşımak yerine boş dize
        // kullanılıyor; PopupMenuButton null değeri seçim saymıyor.
        onSelected: (value) => scope.selectSource(value.isEmpty ? null : value),
        itemBuilder: (_) => <PopupMenuEntry<String>>[
          PopupMenuItem<String>(
            value: '',
            child: _MenuRow(
              label: TTexts.scopeAllCompanies.tr,
              color: TColors().primary,
              selected: selectedId == null,
            ),
          ),
          const PopupMenuDivider(),
          ...scope.selectableSources.map<PopupMenuEntry<String>>(
            (ErpSourceModel source) => PopupMenuItem<String>(
              value: source.id,
              child: _MenuRow(
                label: source.displayName,
                color: scope.sourceColor(source.id),
                selected: selectedId == source.id,
              ),
            ),
          ),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(TSizes().borderRadiusMd),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.apartment, size: 14, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 4),
              Icon(Icons.arrow_drop_down, size: 18, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.label, required this.color, required this.selected});

  final String label;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w400),
          ),
        ),
        if (selected) Icon(Icons.check, size: 16, color: color),
      ],
    );
  }
}
