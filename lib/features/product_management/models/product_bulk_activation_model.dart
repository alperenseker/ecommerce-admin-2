/// FAZ 46 — ürünleri toplu açma / satıştan kaldırma (`/api/products/bulk-activation`).
///
/// K46.1: **açmak** = `isactive = true` ve `status = 'published'`;
/// **satıştan kaldırmak** = `isactive = false` (satırdaki "Активно"
/// anahtarıyla aynı). DB tetikleyicisi isactive ↔ status'u eşliyor: kaldırılan
/// ürün "Черновик", açılan ürün "Опубликовано" sekmesine geçer.
enum ProductBulkAction {
  activate('activate'),
  deactivate('deactivate');

  const ProductBulkAction(this.apiValue);

  /// Gövdedeki `Action` değeri.
  final String apiValue;

  static ProductBulkAction? fromApi(String? value) {
    for (final action in values) {
      if (action.apiValue == value?.toLowerCase()) return action;
    }
    return null;
  }
}

/// `POST /api/products/bulk-activation` cevabının `Data` kısmı — hem önizleme
/// (`DryRun: true`, hiçbir şey yazılmaz) hem uygulama.
class ProductBulkActivationResult {
  const ProductBulkActivationResult({
    this.runId,
    required this.action,
    required this.dryRun,
    this.requested = 0,
    this.changed = 0,
    this.alreadyInState = 0,
    this.skippedMissingInErp = 0,
    this.notFound = 0,
    this.withoutPrice = 0,
    this.withoutImage = 0,
    this.withoutCategory = 0,
  });

  /// Uygulamada işlemin kimliği (geri alma bununla). Önizlemede yok.
  final String? runId;
  final String action;
  final bool dryRun;

  final int requested;

  /// Önizlemede "değişecek", uygulamada "değişen".
  final int changed;
  final int alreadyInState;

  /// 1C'de artık olmayan ürün açılmaz (yalnız activate).
  final int skippedMissingInErp;

  /// Yok ya da kapsam dışı — sunucu ayırt etmiyor (K8).
  final int notFound;

  // Değişecekler arasından, yalnız **bilgi** (K46.3: atlanmaz).
  final int withoutPrice;
  final int withoutImage;
  final int withoutCategory;

  bool get canUndo => !dryRun && changed > 0 && (runId ?? '').isNotEmpty;

  factory ProductBulkActivationResult.fromJson(Map<String, dynamic> json) {
    final runId = json['RunId']?.toString();
    return ProductBulkActivationResult(
      runId: (runId == null || runId.isEmpty) ? null : runId,
      action: (json['Action'] ?? '').toString(),
      dryRun: json['DryRun'] == true,
      requested: _toInt(json['Requested']),
      changed: _toInt(json['Changed']),
      alreadyInState: _toInt(json['AlreadyInState']),
      skippedMissingInErp: _toInt(json['SkippedMissingInErp']),
      notFound: _toInt(json['NotFound']),
      withoutPrice: _toInt(json['WithoutPrice']),
      withoutImage: _toInt(json['WithoutImage']),
      withoutCategory: _toInt(json['WithoutCategory']),
    );
  }
}

/// `POST /api/products/bulk-activation/{runId}/undo` cevabı. Yalnız hâlâ o
/// işlemin bıraktığı durumda olan ürünler geri döner.
class ProductBulkUndoResult {
  const ProductBulkUndoResult({
    required this.runId,
    this.restored = 0,
    this.skippedChangedSince = 0,
    this.skippedOutOfScope = 0,
  });

  final String runId;
  final int restored;
  final int skippedChangedSince;
  final int skippedOutOfScope;

  factory ProductBulkUndoResult.fromJson(Map<String, dynamic> json) {
    return ProductBulkUndoResult(
      runId: (json['RunId'] ?? '').toString(),
      restored: _toInt(json['Restored']),
      skippedChangedSince: _toInt(json['SkippedChangedSince']),
      skippedOutOfScope: _toInt(json['SkippedOutOfScope']),
    );
  }
}

/// `GET /api/products/bulk-activation/runs` satırı.
class ProductBulkRun {
  const ProductBulkRun({
    required this.runId,
    required this.action,
    this.createdAt,
    this.actor = '',
    this.productCount = 0,
    this.erpSources = const [],
    this.undoneAt,
  });

  final String runId;
  final String action;
  final DateTime? createdAt;
  final String actor;
  final int productCount;

  /// İşlemin dokunduğu şirketlerin kodları.
  final List<String> erpSources;

  /// Geri alınmadıysa null (sunucu alanı hiç yazmıyor).
  final DateTime? undoneAt;

  bool get isUndone => undoneAt != null;
  ProductBulkAction? get bulkAction => ProductBulkAction.fromApi(action);

  factory ProductBulkRun.fromJson(Map<String, dynamic> json) {
    final sources = json['ErpSources'];
    return ProductBulkRun(
      runId: (json['RunId'] ?? '').toString(),
      action: (json['Action'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['CreatedAt'] ?? '').toString()),
      actor: (json['Actor'] ?? '').toString(),
      productCount: _toInt(json['ProductCount']),
      erpSources:
          sources is List ? sources.map((s) => s.toString()).toList() : const [],
      undoneAt: DateTime.tryParse((json['UndoneAt'] ?? '').toString()),
    );
  }
}

/// Toplu açma uçlarının hatası. [statusCode] geri almada 404 (işlem yok /
/// kapsam dışı) ile 409'u (zaten geri alındı) ayırmak için taşınıyor.
class ProductBulkActivationException implements Exception {
  const ProductBulkActivationException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
