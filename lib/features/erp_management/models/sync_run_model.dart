/// Bir senkron koşusunun özeti — `sync_runs` tablosunun bir satırı (Faz 9).
///
/// Şirketler ekranında yalnız **son koşu** gösteriliyor
/// (`GET /api/sync-runs/latest`). Koşu geçmişi ekranı Faz 11'in işi.
class SyncRunModel {
  final String id;
  final String erpSourceId;
  final String? erpSourceCode;
  final String? erpSourceName;

  final DateTime? startedAt;
  final DateTime? finishedAt;

  /// `scheduled` ya da tetikleyen kullanıcının kimliği.
  final String triggeredBy;

  /// `running` | `success` | `failed`.
  final String status;

  final int added;
  final int updated;
  final int stockChanged;
  final int priceChanged;
  final int missingInErp;
  final int failedCount;
  final String? errorMessage;

  /// Bitmiş koşular için süre; `running` iken null.
  final double? durationSeconds;

  SyncRunModel({
    this.id = '',
    this.erpSourceId = '',
    this.erpSourceCode,
    this.erpSourceName,
    this.startedAt,
    this.finishedAt,
    this.triggeredBy = '',
    this.status = '',
    this.added = 0,
    this.updated = 0,
    this.stockChanged = 0,
    this.priceChanged = 0,
    this.missingInErp = 0,
    this.failedCount = 0,
    this.errorMessage,
    this.durationSeconds,
  });

  bool get isRunning => status == 'running';
  bool get isFailed => status == 'failed';

  /// Koşuyu gecelik zamanlayıcı mı başlattı.
  bool get isScheduled => triggeredBy == 'scheduled';

  factory SyncRunModel.fromJson(Map<String, dynamic> json) {
    int number(String pascal, String camel) {
      final value = json[pascal] ?? json[camel];
      if (value == null) return 0;
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value.toString()) ?? 0;
    }

    String? text(String pascal, String camel) {
      final value = json[pascal] ?? json[camel];
      if (value == null) return null;
      final result = value.toString();
      return result.isEmpty ? null : result;
    }

    final duration = json['DurationSeconds'] ?? json['durationSeconds'];

    return SyncRunModel(
      id: (json['Id'] ?? json['id'] ?? '').toString(),
      erpSourceId: (json['ErpSourceId'] ?? json['erpSourceId'] ?? '').toString(),
      erpSourceCode: text('ErpSourceCode', 'erpSourceCode'),
      erpSourceName: text('ErpSourceName', 'erpSourceName'),
      startedAt: DateTime.tryParse((json['StartedAt'] ?? json['startedAt'] ?? '').toString()),
      finishedAt: DateTime.tryParse((json['FinishedAt'] ?? json['finishedAt'] ?? '').toString()),
      triggeredBy: (json['TriggeredBy'] ?? json['triggeredBy'] ?? '').toString(),
      status: (json['Status'] ?? json['status'] ?? '').toString(),
      added: number('Added', 'added'),
      updated: number('Updated', 'updated'),
      stockChanged: number('StockChanged', 'stockChanged'),
      priceChanged: number('PriceChanged', 'priceChanged'),
      missingInErp: number('MissingInErp', 'missingInErp'),
      failedCount: number('FailedCount', 'failedCount'),
      errorMessage: text('ErrorMessage', 'errorMessage'),
      durationSeconds: duration is num ? duration.toDouble() : double.tryParse(duration?.toString() ?? ''),
    );
  }
}
