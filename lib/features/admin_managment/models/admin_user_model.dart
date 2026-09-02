/// `GET /api/admin-users` satırı — bir **yönetici hesabı** ve şirket atamaları.
///
/// Faz 23'ün şirket ataması ekranının modeli. Uç `superAdmin`'e kilitli
/// (Faz 18): kimin hangi şirketi göreceğine karar vermek izolasyonun
/// kendisidir, bir admin kendi kapsamını genişletememeli.
///
/// ⚠️ Uç **camelCase** JSON döndürüyor (anonim nesne kuruyor); yine de iki
/// yazım da okunuyor — panelin diğer modellerindeki desen.
class AdminUserModel {
  AdminUserModel({
    required this.userId,
    required this.name,
    required this.surname,
    required this.email,
    required this.role,
    required this.isActive,
    required this.isExempt,
    required this.erpSources,
  });

  final String userId;
  final String name;
  final String surname;
  final String email;
  final String role;
  final bool isActive;

  /// `superAdmin` **muaftır** (karar K4): atama tablosuna bakılmaz, tüm
  /// şirketleri görür. Ekranda seçim kutuları kapalı olmalı.
  final bool isExempt;

  /// Atanmış şirketler. `isExempt` olduğunda **boş gelir** ve bu "hiçbiri"
  /// demek değildir — "hepsi" demektir.
  final List<AdminErpSourceRef> erpSources;

  String get fullName {
    final parts = [name, surname].where((p) => p.trim().isNotEmpty).join(' ');
    return parts.isNotEmpty ? parts : email;
  }

  /// Atamasız `admin` — panelde hiçbir sipariş/ürün göremez (K4).
  bool get hasNoAssignment => !isExempt && erpSources.isEmpty;

  List<String> get erpSourceIds => erpSources.map((s) => s.id).toList();

  factory AdminUserModel.fromJson(Map<String, dynamic> json) {
    dynamic v(String camel, String pascal) => json[camel] ?? json[pascal];

    final raw = (v('erpSources', 'ErpSources') as List<dynamic>?) ?? const [];

    return AdminUserModel(
      userId: v('userId', 'UserId')?.toString() ?? '',
      name: v('name', 'Name')?.toString() ?? '',
      surname: v('surname', 'Surname')?.toString() ?? '',
      email: v('email', 'Email')?.toString() ?? '',
      role: v('role', 'Role')?.toString() ?? '',
      isActive: v('isActive', 'IsActive') as bool? ?? true,
      isExempt: v('isExempt', 'IsExempt') as bool? ?? false,
      erpSources: raw
          .map((e) => AdminErpSourceRef.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  AdminUserModel copyWith({List<AdminErpSourceRef>? erpSources}) =>
      AdminUserModel(
        userId: userId,
        name: name,
        surname: surname,
        email: email,
        role: role,
        isActive: isActive,
        isExempt: isExempt,
        erpSources: erpSources ?? this.erpSources,
      );
}

/// Atama satırındaki şirket referansı (kimlik + kod + görünen ad).
class AdminErpSourceRef {
  AdminErpSourceRef({
    required this.id,
    required this.code,
    required this.displayName,
    required this.isActive,
  });

  final String id;
  final String code;
  final String displayName;
  final bool isActive;

  factory AdminErpSourceRef.fromJson(Map<String, dynamic> json) {
    dynamic v(String camel, String pascal) => json[camel] ?? json[pascal];

    return AdminErpSourceRef(
      id: v('id', 'Id')?.toString() ?? '',
      code: v('code', 'Code')?.toString() ?? '',
      displayName: v('displayName', 'DisplayName')?.toString() ?? '',
      isActive: v('isActive', 'IsActive') as bool? ?? true,
    );
  }
}
