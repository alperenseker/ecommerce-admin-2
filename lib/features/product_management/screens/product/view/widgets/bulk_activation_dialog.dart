import 'package:flutter/material.dart';
import 'package:get/get.dart';
// iconsax geçişli bağımlılık (pubspec'te dependency_overrides → vendor/);
// projedeki diğer dosyalardaki aynı uyarı.
// ignore: depend_on_referenced_packages
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../common/widgets/stats/stat_tile.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/product/product_bulk_activation_service.dart';
import '../../../../controllers/product/product_controller.dart';
import '../../../../models/product_bulk_activation_model.dart';

/// FAZ 46 — seçili ürünleri **toplu açma** ("Сделать активными и видимыми")
/// ya da **satıştan kaldırma** ("Снять с продажи").
///
/// Önce sunucudan önizleme alınır (`DryRun`, hiçbir şey yazılmaz); kullanıcı
/// sayıları görüp onaylarsa uygulanır. Uygulamanın başarı bildiriminde
/// "Отменить" var, işlem "История"dan da geri alınabiliyor.
///
/// K46.1: açılan ürün "Опубликовано", kaldırılan ürün "Черновик" sekmesine
/// geçer (DB tetikleyicisi isactive ↔ status'u eşliyor — satırdaki "Активно"
/// anahtarıyla aynı davranış). K46.3: fiyatsız ürün **atlanmaz**; sayısı
/// yalnız bilgi olarak gösterilir.
Future<void> showBulkActivationDialog(
    BuildContext context, ProductBulkAction action) {
  final products = ProductController.instance.selectedProducts;
  if (products.isEmpty || !ProductBulkActivationService.canWrite) {
    return Future.value();
  }

  if (products.length > ProductBulkActivationService.maxProductsPerRequest) {
    ProductBulkActivationService.notifyWarning(TTexts.bulkTooMany.trParams({
      'count': '${products.length}',
      'max': '${ProductBulkActivationService.maxProductsPerRequest}',
    }));
    return Future.value();
  }

  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _BulkActivationDialog(
      action: action,
      productIds: products.map((p) => p.id).toList(),
    ),
  );
}

class _BulkActivationDialog extends StatefulWidget {
  const _BulkActivationDialog({required this.action, required this.productIds});

  final ProductBulkAction action;
  final List<String> productIds;

  @override
  State<_BulkActivationDialog> createState() => _BulkActivationDialogState();
}

class _BulkActivationDialogState extends State<_BulkActivationDialog> {
  ProductBulkActivationResult? _preview;
  bool _applying = false;

  bool get _activate => widget.action == ProductBulkAction.activate;

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    try {
      final preview = await ProductBulkActivationService.preview(
          widget.productIds, widget.action);
      if (mounted) setState(() => _preview = preview);
    } catch (e) {
      // Önizleme yoksa gösterilecek bir şey de yok: pencere kapanır,
      // sebep bildirimde.
      if (mounted) Navigator.of(context).pop();
      ProductBulkActivationService.notifyError(e);
    }
  }

  Future<void> _apply() async {
    setState(() => _applying = true);

    try {
      final result = await ProductBulkActivationService.apply(
          widget.productIds, widget.action);
      if (!mounted) return;
      Navigator.of(context).pop();

      ProductBulkActivationService.notifyApplied(result);
      // Ürünler sekme değiştirdi: liste sekme ve süzgeçler korunarak
      // yeniden yüklenir, seçim temizlenir.
      ProductBulkActivationService.refreshProductList();
    } catch (e) {
      // Tek transaction: hata varsa hiçbir ürün değişmedi. Pencere açık
      // kalır, kullanıcı tekrar deneyebilir.
      ProductBulkActivationService.notifyError(e);
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodySmall!.apply(color: TColors().darkGrey);
    final preview = _preview;
    final count = '${widget.productIds.length}';

    return AlertDialog(
      backgroundColor: TColors().lightBackground,
      title: TTextWithIcon(
        text: (_activate ? TTexts.bulkActivateTitle : TTexts.bulkDeactivateTitle)
            .trParams({'count': count}),
        icon: _activate ? Iconsax.eye : Iconsax.eye_slash,
      ),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _activate ? TTexts.bulkActivateHint.tr : TTexts.bulkDeactivateHint.tr,
                style: hintStyle,
              ),
              SizedBox(height: TSizes().spaceBtwItems),
              if (preview == null)
                Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: TSizes().sm),
                    Text(TTexts.bulkChecking.tr),
                  ],
                )
              else
                _PreviewView(preview: preview, activate: _activate),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _applying ? null : () => Navigator.of(context).pop(),
          child: Text(TTexts.cancel.tr),
        ),
        ElevatedButton.icon(
          onPressed: !_applying && (preview?.changed ?? 0) > 0 ? _apply : null,
          icon: _applying
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Iconsax.tick_circle, size: 18),
          label: Text(TTexts.bulkApplyCount
              .trParams({'count': '${preview?.changed ?? 0}'})),
        ),
      ],
    );
  }
}

/// Önizleme sayıları + (açmada) bilgi amaçlı eksikler.
class _PreviewView extends StatelessWidget {
  const _PreviewView({required this.preview, required this.activate});

  final ProductBulkActivationResult preview;
  final bool activate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(TTexts.previewNothingChanged.tr, style: theme.textTheme.labelMedium),
        SizedBox(height: TSizes().spaceBtwItems),
        Wrap(
          spacing: TSizes().sm,
          runSpacing: TSizes().sm,
          children: [
            TStatTile(
              label: TTexts.bulkStatChanged.tr,
              value: preview.changed,
              color: Colors.green,
            ),
            TStatTile(
              label: TTexts.bulkStatAlready.tr,
              value: preview.alreadyInState,
            ),
            // Satıştan kaldırmada 1C kontrolü yok (sunucu 0 döndürüyor).
            if (activate)
              TStatTile(
                label: TTexts.bulkStatMissingInErp.tr,
                value: preview.skippedMissingInErp,
                color: preview.skippedMissingInErp > 0 ? Colors.orange : null,
              ),
            TStatTile(
              label: TTexts.bulkStatNotFound.tr,
              value: preview.notFound,
              color: preview.notFound > 0 ? Colors.red : null,
            ),
          ],
        ),

        if (preview.changed == 0) ...[
          SizedBox(height: TSizes().spaceBtwItems),
          Text(TTexts.bulkNothingToChange.tr, style: theme.textTheme.labelLarge),
        ],

        // K46.3 — yalnız bilgi: bu ürünler de açılır.
        if (activate &&
            preview.changed > 0 &&
            (preview.withoutPrice > 0 ||
                preview.withoutImage > 0 ||
                preview.withoutCategory > 0)) ...[
          SizedBox(height: TSizes().spaceBtwItems),
          TContainer(
            width: double.infinity,
            backgroundColor: Colors.white,
            padding: EdgeInsets.all(TSizes().md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(TTexts.bulkInfoTitle.tr, style: theme.textTheme.titleSmall),
                SizedBox(height: TSizes().sm),
                Wrap(
                  spacing: TSizes().sm,
                  runSpacing: TSizes().sm,
                  children: [
                    if (preview.withoutPrice > 0)
                      _infoChip(TTexts.bulkInfoWithoutPrice, preview.withoutPrice),
                    if (preview.withoutImage > 0)
                      _infoChip(TTexts.bulkInfoWithoutImage, preview.withoutImage),
                    if (preview.withoutCategory > 0)
                      _infoChip(
                          TTexts.bulkInfoWithoutCategory, preview.withoutCategory),
                  ],
                ),
                if (preview.withoutPrice > 0) ...[
                  SizedBox(height: TSizes().sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Iconsax.info_circle, size: 16, color: TColors().info),
                      SizedBox(width: TSizes().sm),
                      Expanded(
                        child: Text(
                          TTexts.bulkInfoPriceOnRequest.tr,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _infoChip(String key, int count) => Chip(
        label: Text(key.trParams({'count': '$count'})),
        visualDensity: VisualDensity.compact,
      );
}

// ─── История ────────────────────────────────────────────────────────────────

/// Son toplu işlemler (kapsamdaki) ve geri alma.
Future<void> showBulkActivationHistoryDialog(BuildContext context) {
  return showDialog(
    context: context,
    builder: (_) => const _BulkHistoryDialog(),
  );
}

class _BulkHistoryDialog extends StatefulWidget {
  const _BulkHistoryDialog();

  @override
  State<_BulkHistoryDialog> createState() => _BulkHistoryDialogState();
}

class _BulkHistoryDialogState extends State<_BulkHistoryDialog> {
  static const _limit = 10;

  List<ProductBulkRun> _runs = const [];
  bool _loading = true;
  bool _failed = false;
  String? _undoingRunId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });

    try {
      final runs = await ProductBulkActivationService.runs(limit: _limit);
      if (mounted) {
        setState(() {
          _runs = runs;
          _loading = false;
        });
      }
    } catch (e) {
      ProductBulkActivationService.notifyError(e);
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _undo(ProductBulkRun run) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: TColors().lightBackground,
        title: Text(TTexts.bulkUndoConfirmTitle.tr),
        content: Text(TTexts.bulkUndoConfirm.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(TTexts.cancel.tr),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Iconsax.undo, size: 18),
            label: Text(TTexts.bulkUndo.tr),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _undoingRunId = run.runId);
    // Sonuç (geri alındı / zaten geri alınmış / bulunamadı) bildirimde;
    // her durumda liste tazelenir ki ekranda gerçek durum görünsün.
    await ProductBulkActivationService.undo(run.runId);
    if (!mounted) return;
    setState(() => _undoingRunId = null);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final Widget body;
    if (_loading) {
      body = const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (_failed) {
      body = Row(
        children: [
          Expanded(
            child: Text(TTexts.bulkHistoryFailed.tr,
                style: theme.textTheme.bodyMedium),
          ),
          TextButton.icon(
            onPressed: _load,
            icon: const Icon(Iconsax.refresh, size: 16),
            label: Text(TTexts.refresh.tr),
          ),
        ],
      );
    } else if (_runs.isEmpty) {
      body = Text(TTexts.bulkHistoryEmpty.tr, style: theme.textTheme.bodyMedium);
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _runs.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _runTile(context, _runs[i]),
          ],
        ],
      );
    }

    return AlertDialog(
      backgroundColor: TColors().lightBackground,
      title: TTextWithIcon(text: TTexts.bulkHistoryTitle.tr, icon: Iconsax.clock),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                TTexts.bulkHistoryHint.trParams({'count': '$_limit'}),
                style: theme.textTheme.bodySmall!.apply(color: TColors().darkGrey),
              ),
              SizedBox(height: TSizes().spaceBtwItems),
              TContainer(
                width: double.infinity,
                backgroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                    horizontal: TSizes().md, vertical: TSizes().sm),
                child: body,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(TTexts.close.tr),
        ),
      ],
    );
  }

  Widget _runTile(BuildContext context, ProductBulkRun run) {
    final theme = Theme.of(context);
    final action = run.bulkAction;
    final activate = action == ProductBulkAction.activate;
    final busy = _undoingRunId != null;
    final canUndo = ProductBulkActivationService.canWrite && !run.isUndone;

    final title = action == null
        ? run.action
        : (activate
            ? TTexts.bulkHistoryActionActivate.tr
            : TTexts.bulkHistoryActionDeactivate.tr);

    final meta = [
      _formatDate(run.createdAt),
      if (run.actor.isNotEmpty) run.actor,
    ].join(' · ');

    final Widget trailing;
    if (run.isUndone) {
      trailing = Text(
        TTexts.bulkHistoryUndone.trParams({'date': _formatDate(run.undoneAt)}),
        style: theme.textTheme.labelMedium!.apply(color: TColors().darkGrey),
      );
    } else if (_undoingRunId == run.runId) {
      trailing = const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else {
      trailing = OutlinedButton.icon(
        onPressed: canUndo && !busy ? () => _undo(run) : null,
        icon: const Icon(Iconsax.undo, size: 16),
        label: Text(TTexts.bulkUndo.tr),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: TSizes().sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            activate ? Iconsax.eye : Iconsax.eye_slash,
            size: 20,
            color: run.isUndone ? Colors.grey : TColors().primary,
          ),
          SizedBox(width: TSizes().spaceBtwItems),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$title · ${TTexts.bulkHistoryProducts.trParams({
                        'count': '${run.productCount}'
                      })}',
                  style: theme.textTheme.titleSmall!.apply(
                    decoration: run.isUndone ? TextDecoration.lineThrough : null,
                  ),
                ),
                SizedBox(height: TSizes().xs),
                Text(meta, style: theme.textTheme.bodySmall),
                if (run.erpSources.isNotEmpty) ...[
                  SizedBox(height: TSizes().xs),
                  Wrap(
                    spacing: TSizes().xs,
                    runSpacing: TSizes().xs,
                    children: run.erpSources
                        .map((code) => AppScopeController.instance
                            .sourceChip(code, compact: true, fallback: code))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: TSizes().spaceBtwItems),
          trailing,
        ],
      ),
    );
  }

  /// Sunucu saati UTC; yerel saatle gösterilir.
  static String _formatDate(DateTime? date) =>
      date == null ? '—' : DateFormat('dd/MM/yyyy HH:mm').format(date.toLocal());
}
