import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../data/repositories/erp_sources/erp_source_repository.dart';
import '../../../utils/constants/enums.dart';
import '../../personalization/controllers/user_controller.dart';
import '../models/erp_source_model.dart';

/// **Oturumun şirket bağlamı** (Faz 22).
///
/// Panelin her ekranı "hangi şirket(ler)" sorusunun cevabını buradan okur:
/// giriş yapan adminin şirketleri, superAdmin'in seçtiği filtre, şirketin
/// görünen adı ve rengi.
///
/// ⚠️ **Kapsam sunucuda uygulanıyor (Faz 18/20/21).** Bu denetleyici kapsamı
/// **yeniden uygulamaz** — yalnız *gösterir* ve superAdmin için filtre
/// parametresi taşır. Panelde bir kaydı gizlemek güvenlik DEĞİLDİR: kapsam
/// dışı kayıt API'de zaten 404 dönüyor, buradaki her şey sadece arayüz
/// kolaylığıdır. Bir gün buradaki bir kontrol kaldırılırsa izolasyon
/// bozulmaz; sunucu tarafındaki kaldırılırsa bozulur.
class AppScopeController extends GetxController {
  static AppScopeController get instance => Get.find();

  final ErpSourceRepository _erpSourceRepository = Get.find<ErpSourceRepository>();

  /// Oturumun erişebildiği şirketler. `admin` için **atamaları**,
  /// `superAdmin` için tüm şirketler — ayrımı sunucu yapıyor
  /// (`GET /api/erp-sources` kapsamla süzülü döner, Faz 20).
  final RxList<ErpSourceModel> sources = <ErpSourceModel>[].obs;

  /// **Yalnız superAdmin için** şirket filtresi. `null` = "Tüm şirketler".
  /// Tek şirketli admin bu değeri kullanmaz; onun daralması sunucuda.
  final RxnString selectedSourceId = RxnString();

  final RxBool loading = false.obs;

  /// İlk yükleme tamamlandı mı — "şirket atanmamış" mesajı ancak bundan
  /// sonra gösterilir, yoksa yükleme sırasında yanlış uyarı çıkar.
  final RxBool loaded = false.obs;

  /// Şirket listesi okunamadıysa mesajı (boş liste ile karışmasın diye ayrı).
  final RxString loadError = ''.obs;

  bool get isSuperAdmin =>
      UserController.instance.user.value.role == AppRole.superAdmin;

  // ── Faz 23: yazma yetkisi soruları ───────────────────────────────────────
  //
  // Bunlar **arayüz kolaylığıdır**, güvenlik değil: API Faz 20/21'de bu
  // kuralları zaten uyguluyor (403/404). Panelde gizlemenin tek amacı,
  // adminin dolduramayacağı bir formu doldurup duvara toslamasını önlemek.
  // Yanlış tarafa düşerse (yanlışlıkla "yazabilir" derse) sunucu reddeder.

  /// Şirketler arası **ortak** kaynaklar: nitelik, banner, uygulama ayarları,
  /// medya kütüphanesi, kupon/kampanya. Faz 20'de yazma `superAdmin`'e
  /// kilitlendi.
  bool get canWriteGlobalResources => isSuperAdmin;

  /// `users` / `user_settings` alanları (ad, telefon, rol, hesap durumu,
  /// puan, kredi limiti, ödeme bypass'ı, silme). Faz 21 kararı: bunların
  /// hepsi üç şirketin **ortak** verisi, `admin` hiçbirini yazamaz.
  bool get canWriteCustomerFields => isSuperAdmin;

  /// Yönetici ↔ şirket ataması (`/api/admin-users`). Tamamı `superAdmin`
  /// (Faz 18): bir admin kendi kapsamını genişletememeli.
  bool get canManageAdminAssignments => isSuperAdmin;

  /// Kategori **kökü** = şirketin düğümü. Yeniden adlandırmak şirketi
  /// değiştirmek, silmek alt ağacın tamamını silmek demek (Faz 20-EK).
  bool get canWriteCategoryRoot => isSuperAdmin;

  /// Havale rekvizitleri (`bank_details`) — **K29.6'nın açıkça yazılmış
  /// istisnası**: banka hesabı ortak kaynak değil, **şirkete aittir** (K29.4).
  /// Faz 30'da uçlar kapsamlandı; şirket admini kendi şirketinin satırını
  /// ekler/düzenler, komşusununkini göremez bile.
  ///
  /// Ataması olmayan `admin` yazamaz: API `erpSourceId`'yi zorunlu tutuyor ve
  /// kapsam dışı şirkete 404 dönüyor — boş bir form açtırmanın anlamı yok.
  bool get canWriteBankDetails => isSuperAdmin || sources.isNotEmpty;

  /// Şirket kaydının **BAĞLANTI ve SENKRON** alanları: görünen ad, aktiflik,
  /// senkron anahtarı/saati, `hideWhenNoCategory`. Faz 20 kararı: şirket kaydı
  /// şirketler arası **ortak** kaynaktır, yalnız `superAdmin` yazar
  /// (`PUT /api/erp-sources/{id}` → `[Authorize(Roles = "superAdmin")]`).
  ///
  /// ⚠️ **Varsayılan fiyat listesi BUNA DAHİL DEĞİL** — o şirkete aittir
  /// (K33.1) ve kendi dar ucundan yazılır
  /// (`PATCH /api/erp-sources/{id}/default-price-category`).
  ///
  /// `canWriteGlobalResources` yeniden kullanılmadı: gerekçesi farklı
  /// (Faz 31-EK'te `canWriteBankDetails` için verilmiş karar — gerekçesi ayrı
  /// olan yetki ayrı getter alır). Bir gün bağlantı alanlarından biri şirkete
  /// açılırsa dokunulacak tek yer burasıdır.
  bool get canWriteCompanyConnection => isSuperAdmin;

  /// Birden çok şirket görülebiliyor mu — şirket kolonu/seçicisi buna bakar.
  /// (Çok şirketli `admin` de kolonu görür; süzgeci yalnız superAdmin görür.)
  bool get showsMultipleSources => isSuperAdmin || sources.length > 1;

  /// Şirket seçici yalnız superAdmin'e ve birden çok şirket varken gösterilir.
  bool get showSelector => isSuperAdmin && sources.length > 1;

  /// Ataması olmayan `admin`: listeler boş gelecek, bu bir hata değil (K4).
  bool get hasNoAssignment =>
      loaded.value && !isSuperAdmin && sources.isEmpty && loadError.value.isEmpty;

  /// Tek şirketli admin — üst çubukta salt gösterim rozeti.
  bool get isSingleSource => !isSuperAdmin && sources.length == 1;

  /// Sunucuya gönderilecek filtre. superAdmin dışında **her zaman null**:
  /// adminin daralması kapsamdan gelir, panelden değil.
  String? get filterSourceId => isSuperAdmin ? selectedSourceId.value : null;

  Worker? _userWorker;

  @override
  void onInit() {
    super.onInit();
    load();

    // Kullanıcı bilgisi (dolayısıyla rolü) asenkron geliyor; kimlik değişince
    // liste tazelenmeli — superAdmin ile admin farklı liste görüyor.
    _userWorker = ever<dynamic>(UserController.instance.user, (_) => load());
  }

  @override
  void onClose() {
    _userWorker?.dispose();
    super.onClose();
  }

  /// Şirketleri çeker. Uç kapsamla süzülü döndüğü için burada ek eleme yok.
  Future<void> load() async {
    if (loading.value) return;

    try {
      loading.value = true;
      loadError.value = '';

      final list = await _erpSourceRepository.getErpSources();

      // Pasif şirket seçicide görünmesin; ama gösterim eşlemesi (ad/renk) için
      // listede kalması gerekiyor — o yüzden ayıklamıyoruz, seçici süzüyor.
      sources.assignAll(list);

      // Seçili şirket artık listede değilse (atama değişmiş olabilir)
      // "Tüm şirketler"e dön.
      final selected = selectedSourceId.value;
      if (selected != null && !list.any((s) => s.id == selected)) {
        selectedSourceId.value = null;
      }
    } catch (e) {
      loadError.value = e.toString();
      sources.clear();
    } finally {
      loading.value = false;
      loaded.value = true;
    }
  }

  /// Seçicide gösterilecek şirketler: aktif olanlar.
  List<ErpSourceModel> get selectableSources =>
      sources.where((s) => s.isActive).toList();

  /// Şirket seçimi. Açık listeler kendi denetleyicilerinde
  /// `ever(selectedSourceId, ...)` ile tazeleniyor.
  void selectSource(String? erpSourceId) {
    if (!isSuperAdmin) return;
    if (selectedSourceId.value == erpSourceId) return;
    selectedSourceId.value = erpSourceId;
  }

  /// Kimlik **ya da** kod ile şirket kaydı. API bazı yerlerde kimlik
  /// (`orders.erp_source_id`), bazı yerlerde kod (`products.erpsource`)
  /// döndürüyor; ikisi de burada çözülüyor.
  ErpSourceModel? sourceOf(String? idOrCode) {
    if (idOrCode == null || idOrCode.isEmpty) return null;
    return sources.firstWhereOrNull(
      (s) => s.id == idOrCode || s.code.toLowerCase() == idOrCode.toLowerCase(),
    );
  }

  /// Şirketin görünen adı; çözülemezse verilen değerin kendisi
  /// (kapsam dışı/silinmiş şirket kimliği ekranda boş kalmasın).
  String sourceName(String? idOrCode) {
    if (idOrCode == null || idOrCode.isEmpty) return '';
    return sourceOf(idOrCode)?.displayName ?? idOrCode;
  }

  /// Şirketin kodu (`fores`, `foral`…); çözülemezse boş.
  String sourceCode(String? idOrCode) => sourceOf(idOrCode)?.code ?? '';

  /// Şirket rengi — koda göre **sabit** (liste her yüklendiğinde aynı renk).
  Color sourceColor(String? idOrCode) {
    final source = sourceOf(idOrCode);
    final key = source?.code ?? (idOrCode ?? '');
    if (key.isEmpty) return Colors.grey;

    const palette = <Color>[
      Color(0xFF1565C0), // mavi
      Color(0xFF2E7D32), // yeşil
      Color(0xFF6A1B9A), // mor
      Color(0xFFEF6C00), // turuncu
      Color(0xFF00838F), // camgöbeği
      Color(0xFFAD1457), // koyu pembe
    ];

    var hash = 0;
    for (final unit in key.toLowerCase().codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return palette[hash % palette.length];
  }

  /// Şirket rozeti — liste satırlarında, sipariş başlığında, seçicide.
  /// Şirketi olmayan (eski/`is_legacy`) kayıtta [fallback] gösterilir;
  /// verilmezse hiçbir şey çizilmez.
  Widget sourceChip(String? idOrCode, {bool compact = false, String? fallback}) {
    final name = sourceName(idOrCode);
    if (name.isEmpty) {
      if (fallback == null) return const SizedBox.shrink();
      return _chip(fallback, Colors.grey, compact);
    }
    return _chip(name, sourceColor(idOrCode), compact);
  }

  Widget _chip(String label, Color color, bool compact) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 10,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(TSizes().borderRadiusSm),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: compact ? 11 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
