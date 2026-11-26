/// Excel içe aktarımının sonucu — hem önizleme (`dryRun`) hem uygulama.
///
/// Önizlemede hiçbir şey yazılmaz: `updatedRows` sıfırdır, `changedRows`
/// "uygulanırsa kaç satır değişir" sorusunun cevabıdır.
class ProductImportResult {
  ProductImportResult({
    required this.dryRun,
    required this.totalRows,
    required this.changedRows,
    required this.unchangedRows,
    required this.updatedRows,
    required this.errorRows,
    required this.warningRows,
    required this.fieldCounts,
    required this.issues,
    required this.sample,
    this.file,
  });

  final bool dryRun;
  final int totalRows;
  final int changedRows;
  final int unchangedRows;
  final int updatedRows;
  final int errorRows;
  final int warningRows;

  /// Alan anahtarı → kaç satırda değişecek. Ör. `{"description": 812}`.
  final Map<String, int> fieldCounts;

  final List<ProductImportIssue> issues;
  final List<ProductImportChange> sample;
  final ProductImportFileInfo? file;

  bool get hasErrors => errorRows > 0;
  bool get hasChanges => changedRows > 0;

  factory ProductImportResult.fromJson(Map<String, dynamic> json) {
    return ProductImportResult(
      dryRun: json['DryRun'] ?? true,
      totalRows: json['TotalRows'] ?? 0,
      changedRows: json['ChangedRows'] ?? 0,
      unchangedRows: json['UnchangedRows'] ?? 0,
      updatedRows: json['UpdatedRows'] ?? 0,
      errorRows: json['ErrorRows'] ?? 0,
      warningRows: json['WarningRows'] ?? 0,
      fieldCounts: (json['FieldCounts'] as Map?)
              ?.map((k, v) => MapEntry(k.toString(), (v ?? 0) as int)) ??
          <String, int>{},
      issues: ((json['Issues'] ?? []) as List)
          .map((e) => ProductImportIssue.fromJson(e as Map<String, dynamic>))
          .toList(),
      sample: ((json['Sample'] ?? []) as List)
          .map((e) => ProductImportChange.fromJson(e as Map<String, dynamic>))
          .toList(),
      file: json['File'] == null
          ? null
          : ProductImportFileInfo.fromJson(json['File'] as Map<String, dynamic>),
    );
  }
}

/// Bir satırdaki sorun. `error` satırı uygulanmaz, `warning` uygulanır.
class ProductImportIssue {
  ProductImportIssue({
    required this.row,
    required this.severity,
    required this.message,
    this.productId,
    this.productName,
  });

  final int row;
  final String severity;
  final String message;
  final String? productId;
  final String? productName;

  bool get isError => severity == 'error';

  factory ProductImportIssue.fromJson(Map<String, dynamic> json) {
    return ProductImportIssue(
      row: json['Row'] ?? 0,
      severity: json['Severity'] ?? 'error',
      message: json['Message'] ?? '',
      productId: json['ProductId'],
      productName: json['ProductName'],
    );
  }
}

/// Tek bir alan değişikliği (önizlemede öncesi/sonrası gösterilir).
class ProductImportChange {
  ProductImportChange({
    required this.row,
    required this.productId,
    required this.productName,
    required this.field,
    this.oldValue,
    this.newValue,
  });

  final int row;
  final String productId;
  final String productName;
  final String field;
  final String? oldValue;
  final String? newValue;

  factory ProductImportChange.fromJson(Map<String, dynamic> json) {
    return ProductImportChange(
      row: json['Row'] ?? 0,
      productId: json['ProductId'] ?? '',
      productName: json['ProductName'] ?? '',
      field: json['Field'] ?? '',
      oldValue: json['OldValue'],
      newValue: json['NewValue'],
    );
  }
}

/// Yüklenen dosyanın künyesi — hangi dışa aktarımdan geldiği.
class ProductImportFileInfo {
  ProductImportFileInfo({
    this.exportId,
    this.exportedAt,
    this.exportedBy,
    this.scope,
    this.formatVersion = 0,
  });

  final String? exportId;
  final DateTime? exportedAt;
  final String? exportedBy;
  final String? scope;
  final int formatVersion;

  factory ProductImportFileInfo.fromJson(Map<String, dynamic> json) {
    return ProductImportFileInfo(
      exportId: json['ExportId'],
      exportedAt: json['ExportedAt'] == null
          ? null
          : DateTime.tryParse(json['ExportedAt'].toString()),
      exportedBy: json['ExportedBy'],
      scope: json['Scope'],
      formatVersion: json['FormatVersion'] ?? 0,
    );
  }
}

/// Dışa aktarım süzgeçleri. Hiçbiri verilmezse kapsamdaki tüm ürünler gelir.
class ProductExportFilter {
  ProductExportFilter({
    this.erpSource,
    this.status,
    this.isActive,
    this.hasPrice,
    this.categoryId,
    this.search,
    this.missingDescription = false,
    this.missingShortDescription = false,
    this.missingImage = false,
    this.missingMeasures = false,
    this.warehouseGuids = const [],
    this.page = 1,
    this.pageSize = 3000,
  });

  final String? erpSource;

  /// `published` | `draft`
  final String? status;
  final bool? isActive;

  /// Fiyatı olan / olmayan ürünler. Ölçüt, dosyanın "Fiyat" sütununda görünen
  /// sayının aynısı: şirketin varsayılan fiyat listesindeki değer.
  final bool? hasPrice;

  /// Kategori kimliği ya da kategorisi olmayanlar için `none`.
  final String? categoryId;
  final String? search;

  final bool missingDescription;
  final bool missingShortDescription;
  final bool missingImage;
  final bool missingMeasures;

  /// FAZ 46 — yalnız seçili depolardan birinde şu an fiziksel stoğu olan
  /// ürünler (K46.2). Boş = depo süzgeci yok.
  final List<String> warehouseGuids;

  final int page;
  final int pageSize;

  ProductExportFilter copyWith({
    String? erpSource,
    String? status,
    bool? isActive,
    bool? hasPrice,
    String? categoryId,
    String? search,
    bool? missingDescription,
    bool? missingShortDescription,
    bool? missingImage,
    bool? missingMeasures,
    List<String>? warehouseGuids,
    int? page,
    int? pageSize,
    bool clearErpSource = false,
    bool clearStatus = false,
    bool clearIsActive = false,
    bool clearHasPrice = false,
    bool clearCategory = false,
  }) {
    return ProductExportFilter(
      erpSource: clearErpSource ? null : (erpSource ?? this.erpSource),
      status: clearStatus ? null : (status ?? this.status),
      isActive: clearIsActive ? null : (isActive ?? this.isActive),
      hasPrice: clearHasPrice ? null : (hasPrice ?? this.hasPrice),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      search: search ?? this.search,
      missingDescription: missingDescription ?? this.missingDescription,
      missingShortDescription:
          missingShortDescription ?? this.missingShortDescription,
      missingImage: missingImage ?? this.missingImage,
      missingMeasures: missingMeasures ?? this.missingMeasures,
      warehouseGuids: warehouseGuids ?? this.warehouseGuids,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
    );
  }

  Map<String, dynamic> toJson() => {
        if (erpSource != null && erpSource!.isNotEmpty) 'ErpSource': erpSource,
        if (status != null) 'Status': status,
        if (isActive != null) 'IsActive': isActive,
        if (hasPrice != null) 'HasPrice': hasPrice,
        if (categoryId != null && categoryId!.isNotEmpty) 'CategoryId': categoryId,
        if (search != null && search!.trim().isNotEmpty) 'Search': search!.trim(),
        if (missingDescription) 'MissingDescription': true,
        if (missingShortDescription) 'MissingShortDescription': true,
        if (missingImage) 'MissingImage': true,
        if (missingMeasures) 'MissingMeasures': true,
        if (warehouseGuids.isNotEmpty) 'WarehouseGuids': warehouseGuids,
        'Page': page,
        'PageSize': pageSize,
      };
}

/// İndirilen dosya ve kaç ürünün süzgece uyduğu.
///
/// `totalCount` dosyadaki satır sayısından büyükse dosya yalnız bir sayfa
/// taşıyor demektir; panel kullanıcıyı uyarır.
class ProductExportFile {
  ProductExportFile({
    required this.bytes,
    required this.fileName,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  final List<int> bytes;
  final String fileName;
  final int totalCount;
  final int page;
  final int pageSize;

  int get pageCount => pageSize <= 0 ? 1 : (totalCount / pageSize).ceil();

  /// Süzgece uyan ürünler tek dosyaya sığmadı — kalanı sonraki sayfalarda.
  bool get isPartial => totalCount > pageSize;
}
