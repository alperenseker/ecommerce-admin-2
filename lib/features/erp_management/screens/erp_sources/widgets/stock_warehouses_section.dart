import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
// iconsax geçişli bağımlılık (pubspec'te dependency_overrides → vendor/);
// projedeki diğer dosyalardaki aynı uyarı.
// ignore: depend_on_referenced_packages
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../common/widgets/stats/stat_tile.dart';
import '../../../../../common/widgets/warehouses/warehouse_picker.dart';
import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/erp_source_controller.dart';
import '../../../models/erp_source_model.dart';
import '../../../models/warehouse_model.dart';

/// FAZ 46 (K46.4) — **"Склады для остатков на сайте"**, şirket başına.
///
/// Site stoğu bugün 1C'deki bütün depoların toplamı. Burada depo seçilirse
/// stok yalnız seçili depolardan hesaplanır (Σ fiziksel − rezerv); **hiçbiri
/// seçilmezse bütün depolar** (bugünkü davranış, ayar kapalı).
///
/// Ayar şirkete aittir: kart yalnız kapsamdaki şirketler için çiziliyor, yani
/// kartı gören `admin` de yazabilir (dar uç `PATCH {id}/stock-warehouses`,
/// `guest-prices` / `default-price-category` deseni); `superAdmin` hepsinde.
///
/// Etki **bir sonraki senkronda** — kaydettikten sonra "Синхронизировать
/// сейчас" öneriliyor (kartın mevcut senkron tetiği).
///
/// Depo listesi alınamazsa (uç henüz yayında değil, FAZ 46 SQL'i koşulmadı)
/// bölüm **hiç çizilmez**; liste boş ama uç çalışıyorsa (depolar ilk v2
/// senkronunda dolar) kısa bir not gösterilir.
class StockWarehousesSection extends StatefulWidget {
  const StockWarehousesSection({
    super.key,
    required this.controller,
    required this.source,
    required this.busy,
    required this.syncAvailable,
  });

  final ErpSourceController controller;
  final ErpSourceModel source;

  /// Kartta bir işlem sürüyor (`busySourceId`).
  final bool busy;

  /// Senkron uçları yayında mı — "Синхронизировать сейчас" yalnız o zaman.
  final bool syncAvailable;

  @override
  State<StockWarehousesSection> createState() => _StockWarehousesSectionState();
}

enum _SectionState { loading, hidden, empty, ready }

class _StockWarehousesSectionState extends State<StockWarehousesSection> {
  _SectionState _state = _SectionState.loading;
  List<WarehouseModel> _warehouses = const [];

  /// Sunucuda kayıtlı seçim ve ekrandaki taslak.
  Set<String> _saved = <String>{};
  Set<String> _draft = <String>{};

  /// Son önizleme — taslak değişince eskir ve kaldırılır.
  StockWarehousesPreview? _preview;
  bool _previewing = false;
  bool _saving = false;

  /// Kaydedildi; senkron önerisi gösteriliyor.
  bool _savedNotice = false;

  bool get _dirty => !setEquals(_draft, _saved);
  bool get _locked => widget.busy || _saving;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant StockWarehousesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source.id != widget.source.id) _load();
  }

  Future<void> _load() async {
    // initState'ten çağrılınca durum zaten `loading` (setState gerekmez).
    if (_state != _SectionState.loading) {
      setState(() => _state = _SectionState.loading);
    }

    final result =
        await widget.controller.loadStockWarehouseOptions(widget.source);
    if (!mounted) return;

    // Okunamadı ya da FAZ 46 SQL'i yok (boş liste + mesaj): sessizce gizli.
    if (result == null || (result.items.isEmpty && result.message.isNotEmpty)) {
      setState(() => _state = _SectionState.hidden);
      return;
    }

    final saved = _resolve(
      result.items,
      result.items.where((w) => w.isStockSource).map((w) => w.guid),
    );
    // `IsStockSource` gelmediyse şirket kaydındaki listeye düş.
    final fallback = saved.isEmpty
        ? _resolve(result.items, widget.source.stockWarehouses ?? const [])
        : saved;

    setState(() {
      _warehouses = result.items;
      _saved = fallback;
      _draft = {...fallback};
      _preview = null;
      _savedNotice = false;
      _state = result.items.isEmpty ? _SectionState.empty : _SectionState.ready;
    });
  }

  /// Sunucunun döndürdüğü GUID'leri listedeki yazımlarıyla eşler (büyük/küçük
  /// harf duyarsız); listede olmayanı düşürür.
  static Set<String> _resolve(
      List<WarehouseModel> warehouses, Iterable<String> guids) {
    final byKey = {for (final w in warehouses) w.guid.toLowerCase(): w.guid};
    return guids
        .map((g) => byKey[g.toLowerCase()])
        .whereType<String>()
        .toSet();
  }

  /// Gönderilecek liste: depo listesinin sırasıyla (kararlı gövde).
  List<String> get _draftList =>
      _warehouses.map((w) => w.guid).where(_draft.contains).toList();

  void _setDraft(Set<String> draft) => setState(() {
        _draft = draft;
        _preview = null;
        _savedNotice = false;
      });

  void _toggle(String guid, bool value) {
    final next = {..._draft};
    if (value) {
      next.add(guid);
    } else {
      next.remove(guid);
    }
    _setDraft(next);
  }

  Future<void> _runPreview() async {
    setState(() => _previewing = true);
    final sent = {..._draft};

    final result =
        await widget.controller.previewStockWarehouses(widget.source, _draftList);
    if (!mounted) return;

    setState(() {
      _previewing = false;
      // Bu arada taslak değiştiyse önizleme artık ona ait değil.
      if (result != null && setEquals(sent, _draft)) _preview = result.preview;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    final result =
        await widget.controller.saveStockWarehouses(widget.source, _draftList);
    if (!mounted) return;

    setState(() {
      _saving = false;
      if (result == null) return;

      _saved = _resolve(_warehouses, result.warehouseGuids);
      _draft = {..._saved};
      _preview = result.preview ?? _preview;
      _savedNotice = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_state) {
      case _SectionState.loading:
      case _SectionState.hidden:
        return const SizedBox.shrink();
      case _SectionState.empty:
        return Padding(
          padding: EdgeInsets.only(bottom: TSizes().spaceBtwItems),
          child: _note(
            context,
            '${TTexts.stockWarehousesTitle.tr}: ${TTexts.stockWarehousesEmpty.tr}',
            TColors().darkGrey,
          ),
        );
      case _SectionState.ready:
        return Padding(
          padding: EdgeInsets.only(bottom: TSizes().spaceBtwItems),
          child: _section(context),
        );
    }
  }

  Widget _section(BuildContext context) {
    final theme = Theme.of(context);

    final summary = _saved.isEmpty
        ? TTexts.stockWarehousesAllSummary.tr
        : TTexts.stockWarehousesSelectedSummary.trParams({
            'count': '${_saved.length}',
            'total': '${_warehouses.length}',
          });

    return Theme(
      // Kartın diğer alanları gibi çizgisiz.
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.only(bottom: TSizes().sm),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        leading: const Icon(Iconsax.building_4),
        title: Text(TTexts.stockWarehousesTitle.tr, style: theme.textTheme.titleSmall),
        subtitle: Text(
          _dirty ? '$summary · ${TTexts.stockWarehousesUnsaved.tr}' : summary,
          style: theme.textTheme.bodySmall!.apply(
            color: _dirty ? Colors.orange.shade800 : TColors().darkGrey,
          ),
        ),
        children: [
          _note(context, TTexts.stockWarehousesHelper.tr, TColors().darkGrey),
          SizedBox(height: TSizes().sm),
          TContainer(
            width: double.infinity,
            showBorder: true,
            borderColor: Colors.grey.shade300,
            padding: EdgeInsets.symmetric(horizontal: TSizes().sm),
            // Satırların mürekkep efekti beyaz kutunun altında kalmasın.
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (final warehouse in _warehouses)
                    WarehouseOptionTile(
                      warehouse: warehouse,
                      selected: _draft.contains(warehouse.guid),
                      enabled: !_locked,
                      onChanged: (value) => _toggle(warehouse.guid, value),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: TSizes().spaceBtwItems),
          Wrap(
            spacing: TSizes().spaceBtwItems,
            runSpacing: TSizes().spaceBtwItems / 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: _locked || _draft.isEmpty ? null : () => _setDraft(<String>{}),
                child: Text(TTexts.warehousePickerClearGroup.tr),
              ),
              OutlinedButton.icon(
                onPressed: _locked || _previewing ? null : _runPreview,
                icon: _previewing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Iconsax.eye, size: 16),
                label: Text(TTexts.stockWarehousesPreview.tr),
              ),
              ElevatedButton.icon(
                onPressed: _locked || !_dirty ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Iconsax.tick_circle, size: 16),
                label: Text(TTexts.save.tr),
              ),
            ],
          ),
          if (_preview != null) ...[
            SizedBox(height: TSizes().spaceBtwItems),
            _previewBox(context, _preview!),
          ],
          if (_savedNotice) ...[
            SizedBox(height: TSizes().spaceBtwItems),
            _savedBox(context),
          ],
        ],
      ),
    );
  }

  Widget _previewBox(BuildContext context, StockWarehousesPreview preview) {
    final theme = Theme.of(context);

    return TContainer(
      width: double.infinity,
      padding: EdgeInsets.all(TSizes().md),
      backgroundColor: TColors().info.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _savedNotice
                ? TTexts.stockWarehousesPreviewSavedTitle.tr
                : TTexts.stockWarehousesPreviewTitle.tr,
            style: theme.textTheme.titleSmall,
          ),
          SizedBox(height: TSizes().sm),
          Wrap(
            spacing: TSizes().sm,
            runSpacing: TSizes().sm,
            children: [
              TStatTile(
                label: TTexts.stockWarehousesPreviewProducts.tr,
                value: preview.products,
              ),
              TStatTile(
                label: TTexts.stockWarehousesPreviewInStockNow.tr,
                value: preview.inStockNow,
              ),
              TStatTile(
                label: TTexts.stockWarehousesPreviewInStockAfter.tr,
                value: preview.inStockAfter,
                color: Colors.green,
              ),
              TStatTile(
                label: TTexts.stockWarehousesPreviewStockChanged.tr,
                value: preview.stockChanged,
                color: preview.stockChanged > 0 ? Colors.orange : null,
              ),
            ],
          ),
          if (!_savedNotice) ...[
            SizedBox(height: TSizes().sm),
            Text(TTexts.previewNothingChanged.tr, style: theme.textTheme.labelMedium),
          ],
        ],
      ),
    );
  }

  /// Kaydedildi → etki bir sonraki senkronda; şimdi senkronlamayı öner.
  Widget _savedBox(BuildContext context) {
    final color = TColors().success;

    return TContainer(
      width: double.infinity,
      padding: EdgeInsets.all(TSizes().md),
      backgroundColor: color.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _note(context, TTexts.stockWarehousesNextSync.tr, color),
          if (widget.syncAvailable) ...[
            SizedBox(height: TSizes().sm),
            ElevatedButton.icon(
              onPressed: widget.busy
                  ? null
                  : () {
                      setState(() => _savedNotice = false);
                      widget.controller.triggerSync(widget.source);
                    },
              icon: const Icon(Iconsax.refresh, size: 16),
              label: Text(TTexts.syncNow.tr),
            ),
          ],
        ],
      ),
    );
  }

  Widget _note(BuildContext context, String text, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Iconsax.info_circle, size: 16, color: color),
        SizedBox(width: TSizes().spaceBtwItems / 2),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall!.apply(color: color),
          ),
        ),
      ],
    );
  }
}
