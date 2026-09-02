/// Faz 24 — **şirket kırılımı** satırı (`GET /api/order-stats/by-source`).
///
/// Bir şirketin (ya da şirketi olmayan eski siparişlerin) dönem içindeki
/// ciro / sipariş / satılan adet toplamı. Uç kapsamla süzülü döner: `admin`
/// yalnız kendi şirketlerinin satırını alır, `superAdmin` hepsini.
class SourceStatsModel {
  /// `erp_sources.id`. Şirketi olmayan (eski/`is_legacy`) siparişlerin
  /// satırında **null** — bu satır yalnız `superAdmin`'e döner.
  final String? erpSourceId;

  /// `fores`, `foral`… Şirketsiz satırda boş.
  final String code;

  /// Şirketin görünen adı. Şirketsiz satırda boş; ekranda "şirketsiz"
  /// etiketi gösterilir.
  final String displayName;

  final int totalOrders;
  final double totalRevenue;
  final int totalItemsSold;

  const SourceStatsModel({
    required this.erpSourceId,
    required this.code,
    required this.displayName,
    required this.totalOrders,
    required this.totalRevenue,
    required this.totalItemsSold,
  });

  /// Şirketi olmayan (eski) siparişlerin satırı mı?
  bool get isUnassigned => erpSourceId == null || erpSourceId!.isEmpty;

  factory SourceStatsModel.fromJson(Map<String, dynamic> json) {
    return SourceStatsModel(
      erpSourceId: json['erpSourceId'] as String?,
      code: (json['code'] ?? '').toString(),
      displayName: (json['displayName'] ?? '').toString(),
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0.0,
      totalItemsSold: (json['totalItemsSold'] as num?)?.toInt() ?? 0,
    );
  }
}
