import 'dart:convert';

/// **Hızlı hesap geçişi için yerelde saklanan hesap kaydı** (Faz 32).
///
/// Panelde her yönetici hesabı farklı şirketleri görüyor; gün içinde
/// şirket değiştirmek için çıkış yapıp yeniden giriş yapmak yerine
/// tek tıkla hesaplar arası geçiş yapılıyor. Bu model o listenin bir satırı.
///
/// ⚠️ **Kayıt yalnız bu tarayıcıda/cihazda durur** (GetStorage → localStorage).
/// Sunucuya hiçbir şey gönderilmez, başka bir cihaza taşınmaz.
class SavedAccountModel {
  /// `users.userId` — listede kimliği bu belirler (e-posta değişebilir).
  final String userId;

  final String email;

  /// Geçişte yeniden giriş yapmak için gereken parola. **Boş olabilir:**
  /// o zaman hesap listede görünür ama tek tıkla geçilemez, kullanıcı giriş
  /// ekranına yönlendirilir. Depoya [_mask] ile maskelenerek yazılır.
  final String password;

  final String fullName;
  final String profileImage;

  /// `AppRole.name` — listede superAdmin/admin ayrımı görünsün diye.
  final String role;

  /// Hesabın son aktifken gördüğü şirketler (yalnız gösterim). Başka bir
  /// hesabın şirketleri giriş yapmadan bilinemez, bu yüzden hesap aktifken
  /// [AppScopeController]'dan alınıp saklanan bir anlık görüntüdür.
  final List<String> companies;

  final DateTime lastUsedAt;

  const SavedAccountModel({
    required this.userId,
    required this.email,
    this.password = '',
    this.fullName = '',
    this.profileImage = '',
    this.role = '',
    this.companies = const <String>[],
    required this.lastUsedAt,
  });

  /// Tek tıkla geçilebilir mi — parola saklanmamışsa giriş ekranı gerekir.
  bool get hasCredentials => password.isNotEmpty;

  /// Listede gösterilecek ad; ad/soyad boşsa e-postanın kullanıcı kısmı.
  String get displayName {
    final name = fullName.trim();
    if (name.isNotEmpty) return name;
    final at = email.indexOf('@');
    return at > 0 ? email.substring(0, at) : email;
  }

  /// Avatar yerine kullanılan baş harfler.
  String get initials {
    final source = displayName.trim();
    if (source.isEmpty) return '?';
    final parts = source.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  SavedAccountModel copyWith({
    String? email,
    String? password,
    String? fullName,
    String? profileImage,
    String? role,
    List<String>? companies,
    DateTime? lastUsedAt,
  }) {
    return SavedAccountModel(
      userId: userId,
      email: email ?? this.email,
      password: password ?? this.password,
      fullName: fullName ?? this.fullName,
      profileImage: profileImage ?? this.profileImage,
      role: role ?? this.role,
      companies: companies ?? this.companies,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'email': email,
        'secret': _mask(password),
        'fullName': fullName,
        'profileImage': profileImage,
        'role': role,
        'companies': companies,
        'lastUsedAt': lastUsedAt.toIso8601String(),
      };

  factory SavedAccountModel.fromJson(Map<String, dynamic> json) {
    return SavedAccountModel(
      userId: json['userId']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      password: _unmask(json['secret']?.toString() ?? ''),
      fullName: json['fullName']?.toString() ?? '',
      profileImage: json['profileImage']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      companies: (json['companies'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[],
      lastUsedAt: DateTime.tryParse(json['lastUsedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  // ── Maskeleme ────────────────────────────────────────────────────────────
  //
  // ⚠️ Bu ŞİFRELEME DEĞİL. Parolanın tarayıcının localStorage'ında düz metin
  // durmasını engelleyen bir maskelemedir: depoyu gözle açan biri parolayı
  // okuyamaz, ama anahtar uygulamanın içinde olduğu için depoya erişebilen
  // kod her zaman geri çevirebilir. Ortak kullanılan bir bilgisayarda hesabı
  // listede bırakmamak gerekir — çıkış yapmak aktif hesabı listeden düşürür.

  static const String _key = 'fores.admin.account-switch.v1';

  static String _mask(String raw) {
    if (raw.isEmpty) return '';
    final bytes = utf8.encode(raw);
    final keyBytes = utf8.encode(_key);
    final out = List<int>.generate(
      bytes.length,
      (i) => bytes[i] ^ keyBytes[i % keyBytes.length],
    );
    return base64Encode(out);
  }

  static String _unmask(String stored) {
    if (stored.isEmpty) return '';
    try {
      final bytes = base64Decode(stored);
      final keyBytes = utf8.encode(_key);
      final out = List<int>.generate(
        bytes.length,
        (i) => bytes[i] ^ keyBytes[i % keyBytes.length],
      );
      return utf8.decode(out);
    } catch (_) {
      // Bozuk kayıt: parolasız hesap gibi davranır, kullanıcı yeniden girer.
      return '';
    }
  }
}
