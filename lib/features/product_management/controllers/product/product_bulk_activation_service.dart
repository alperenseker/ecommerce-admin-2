import 'package:flutter/material.dart';
import 'package:get/get.dart';
// iconsax geçişli bağımlılık (pubspec'te dependency_overrides → vendor/);
// projedeki diğer dosyalardaki aynı uyarı.
// ignore: depend_on_referenced_packages
import 'package:iconsax/iconsax.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';

import '../../../../data/repositories/products/products_repository.dart';
import '../../../../utils/constants/enums.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../../personalization/controllers/user_controller.dart';
import '../../models/product_bulk_activation_model.dart';
import 'product_controller.dart';
import 'sales_unit_service.dart';

/// FAZ 46 — seçili ürünleri **toplu açma / satıştan kaldırma**nın paneldeki
/// tek yolu (`/api/products/bulk-activation`).
///
/// Akış: önizleme (`DryRun`) → onay → uygulama → başarı bildiriminde
/// "Отменить" → ürün listesi tazelenir. Geri alma "История" penceresinden de
/// yapılabiliyor. Sayılar sunucudan gelir; panel hiçbir şeyi kendisi saymaz.
class ProductBulkActivationService {
  ProductBulkActivationService._();

  /// Sunucunun tek istekte kabul ettiği en çok ürün.
  static const int maxProductsPerRequest = 10000;

  /// Toplu açma da bir **ürün yazma** işlemi: Faz 37'nin toplu satış birimiyle
  /// aynı kural (rol `admin`/`superAdmin` + `updateProducts` izni). Kilit
  /// arayüz kolaylığıdır; gerçek kapı ucun rol niteliği ve sunucudaki kapsam.
  static bool get canWrite => SalesUnitService.canWrite;

  /// "История"yı görmek: uç `admin,superAdmin` rolüne açık (izin aranmıyor).
  /// Geri alma düğmesi yine [canWrite]'a bağlı.
  static bool get canViewHistory {
    final role = UserController.instance.user.value.role;
    return role == AppRole.admin || role == AppRole.superAdmin;
  }

  static ProductRepository get _repository => Get.find<ProductRepository>();

  /// Önizleme — hiçbir şey yazılmaz.
  static Future<ProductBulkActivationResult> preview(
          List<String> productIds, ProductBulkAction action) =>
      _repository.bulkActivation(
          productIds: productIds, action: action, dryRun: true);

  /// Uygulama — tek transaction; önceki durum sunucuda saklanır.
  static Future<ProductBulkActivationResult> apply(
          List<String> productIds, ProductBulkAction action) =>
      _repository.bulkActivation(
          productIds: productIds, action: action, dryRun: false);

  static Future<List<ProductBulkRun>> runs({int limit = 10}) =>
      _repository.fetchBulkActivationRuns(limit: limit);

  /// İşlemi geri alır ve sonucu bildirir. Geri alındıysa `true` (liste
  /// tazelenir). 409 (zaten geri alındı) ve 404 (işlem yok / kapsam dışı)
  /// hata değil, uyarı olarak anlatılır.
  static Future<bool> undo(String runId) async {
    try {
      final result = await _repository.undoBulkActivation(runId);

      final details = [
        if (result.skippedChangedSince > 0)
          TTexts.bulkUndoSkippedChanged
              .trParams({'count': '${result.skippedChangedSince}'}),
        if (result.skippedOutOfScope > 0)
          TTexts.bulkUndoSkippedScope
              .trParams({'count': '${result.skippedOutOfScope}'}),
      ];

      _notify(
        NotificationType.success,
        TTexts.bulkUndone.trParams({'count': '${result.restored}'}),
        details.isEmpty ? null : details.join('\n'),
      );
      refreshProductList();
      return true;
    } on ProductBulkActivationException catch (e) {
      if (e.statusCode == 409) {
        _notify(NotificationType.warning, TTexts.bulkUndoAlready.tr, null);
      } else if (e.statusCode == 404) {
        _notify(NotificationType.warning, TTexts.bulkUndoNotFound.tr, null);
      } else {
        notifyError(e);
      }
      return false;
    } catch (e) {
      notifyError(e);
      return false;
    }
  }

  /// Uygulamanın başarı bildirimi; geri alınabiliyorsa **"Отменить"**
  /// düğmesiyle. Bildirim normalden uzun kalıyor (geri alma fırsatı) ama
  /// kaçırılırsa aynı işlem "История"dan da geri alınabiliyor.
  static void notifyApplied(ProductBulkActivationResult result) {
    final context = Get.context;
    if (context == null || !context.mounted) return;

    final runId = result.runId;
    final canUndo = result.canUndo && runId != null;

    OverlayEntry? entry;
    var used = false;

    entry = TNotificationOverlay.success(
      context: context,
      title: TTexts.bulkApplied.trParams({'count': '${result.changed}'}),
      subTitle: canUndo ? TTexts.bulkAppliedUndoHint.tr : null,
      duration: Duration(seconds: canUndo ? 15 : 4),
      action: canUndo
          ? TextButton.icon(
              onPressed: () {
                if (used) return;
                used = true;
                TNotificationOverlay.close(entry);
                undo(runId);
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Iconsax.undo, size: 16),
              label: Text(TTexts.bulkUndo.tr),
            )
          : null,
    );
  }

  static void notifyError(Object error) => _notify(
        NotificationType.error,
        TTexts.ohSnap.tr,
        error.toString(),
        duration: const Duration(seconds: 8),
      );

  static void notifyWarning(String title) =>
      _notify(NotificationType.warning, title, null);

  /// Açık ürün listesini (sekme ve süzgeçler korunarak) yeniden yükler;
  /// seçim temizlenir (`refreshData`). Liste açık değilse bir şey yapmaz.
  static void refreshProductList() {
    if (Get.isRegistered<ProductController>()) {
      ProductController.instance.refreshData();
    }
  }

  // Bildirimler bir BuildContext istiyor; panel kapanmış olabilir diye
  // context'in hâlâ var olduğu doğrulanıyor (ProductExcelController deseni).
  static void _notify(
    NotificationType type,
    String title,
    String? subTitle, {
    Duration duration = const Duration(seconds: 4),
  }) {
    final context = Get.context;
    if (context == null || !context.mounted) return;
    TNotificationOverlay.show(
      context: context,
      type: type,
      title: title,
      subTitle: subTitle,
      duration: duration,
      // `success/error/warning` kısayollarının aralığı (show'un kendi
      // varsayılanı 20).
      spacing: 10,
    );
  }
}
